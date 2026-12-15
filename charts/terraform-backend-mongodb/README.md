# Helm chart for Terraform Backend MongoDB

This Helm chart deploys [Terraform Backend MongoDB](https://github.com/devpro/terraform-backend-mongodb) on a Kubernetes cluster.

## Getting started

Start with the [documentation](https://kwt.devpro.fr/custom-charts/terraform-backend-mongodb.html).

## Usage

Add the chart repository:

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm repo update
```

Create the `values.yaml` file to override [default values](values.yaml).

Install the application:

```bash
helm upgrade --install tfbackend devpro/terraform-backend-mongodb -f values.yaml --namespace tfbackend --create-namespace
```

## Database connection

The chart fills `DatabaseSettings__ConnectionString` from one of three sources.
The first source that is set wins, in this order:

1. `webapi.db.connectionStringSecretKeyRef`: a Secret that already exists.
2. `webapi.db.connectionString`: a chart value.
3. `mongodb.enabled`: the bundled MongoDB.

The chart does not render when no source is set, or when the bundled MongoDB has no `mongodb.auth.rootPassword`.
The error message names the missing value.

### Option 1: external MongoDB, connection string in a Secret

This option is recommended for production.
The chart only refers to the Secret, so the connection string never appears in the values files or in the Helm release history.

Create the Secret with `kubectl`, External Secrets Operator, Sealed Secrets or a GitOps tool:

```bash
kubectl create secret generic tfbackend-db \
  --namespace tfbackend \
  --from-literal=connectionString='mongodb+srv://user:pass@cluster.mongodb.net'
```

Refer to it in the values:

```yaml
webapi:
  db:
    databaseName: "tfbackend"
    connectionStringSecretKeyRef:
      name: tfbackend-db
      key: connectionString
```

### Option 2: external MongoDB, connection string in the values

The chart renders the connection string as a plain environment variable.
The password is then readable in the values file, in the Helm release history and in the Pod specification.

```yaml
webapi:
  db:
    connectionString: "mongodb+srv://user:pass@cluster.mongodb.net"
    databaseName: "tfbackend"
```

### Option 3: bundled MongoDB

This option is for demos and tests only: the database is one Pod with a volume, without any backup.
The chart builds the connection string from the root password, and renders it as a plain environment variable.

```yaml
mongodb:
  enabled: true
  auth:
    rootPassword: "changeme"
```

## Authentication hardening

Application version 1.3.0 adds three protections:

- A lockout after several failed attempts.
- A short cache of the verified credentials.
- A log of the authentication failures, with the address of the caller.

The defaults under `authentication` in [values.yaml](values.yaml) suit most deployments.

### Why a lockout

The `http` backend of Terraform sends the password with every request.
The server verifies it each time with BCrypt, so every failed guess costs CPU time.
The lockout limits this cost.

A lockout applies to a username and a source address together.
With the username alone, anybody on the internet could lock the real operator out.

### Trusted proxies

The lockout and the failure log need the real address of the caller.
Behind an ingress, the application only reads this address if it trusts the proxy.
Otherwise all callers share the address of the proxy, and an attacker can lock the real operator out.

`network.trustAllProxies` is therefore `true` by default.
This is safe when the Pod is reachable through the ingress alone.

When untrusted workloads can reach the Service directly, name the network of the ingress instead:

```yaml
network:
  trustAllProxies: false
  knownNetworks:
    - 10.42.0.0/16
```

### Network policy

`networkPolicy.enabled` only admits the ingress controller, which makes `trustAllProxies: true` safe.
No other workload can then reach the Pod and forge its source address.
The CNI of the cluster must enforce NetworkPolicy.

The defaults match the Traefik of k3s and RKE2.
Another controller needs its namespace and Pod labels, for example with ingress-nginx:

```yaml
networkPolicy:
  enabled: true
  ingressControllerNamespace: ingress-nginx
  ingressControllerPodSelector:
    app.kubernetes.io/name: ingress-nginx
```

### Rate limiting

The ingress is the right place to limit the requests of a source address.
It rejects a request before the application spends any CPU time, and it keeps one counter for all replicas.

The annotation depends on the ingress controller, for example with ingress-nginx:

```yaml
ingress:
  enabled: true
  annotations:
    nginx.ingress.kubernetes.io/limit-rps: "10"
```

### TLS

TLS is mandatory for this application.
Every request carries the password, so one plaintext hop exposes the state of every workspace in the tenant.
The `skip_cert_verification` setting of a Terraform backend block removes this protection.

The ingress must also send the HSTS header, so that a client never uses plain HTTP after its first visit:

- ingress-nginx adds it by default to a host with TLS.
- Traefik needs a `Middleware` with `headers.stsSeconds: 31536000`, named in the `traefik.ingress.kubernetes.io/router.middlewares` annotation.

## State history

Application version 1.3.1 computes the history of a state in a background worker, after the write returns.
A large state therefore never slows a `terraform apply`.

The defaults under `history` in [values.yaml](values.yaml) suit most deployments.
A change above `history.maxDiffComparisons` is set aside, with an error that names the array.
With `dotnet.openTelemetry.enabled`, the collector also receives this error, as a span and a counter.

## Database security

The database holds the Terraform state of every workspace in clear text, with every secret in it.
It needs the same protection as a secret store:

- Encryption at rest, of the volume or of the MongoDB storage engine.
- A read-only user for each application that reads `tf_state`, and a read-write user for the backend alone.
- Network access from the backend and these applications only.
- The same access control and retention for the backups as for the database.

## Going further

Check the [contribution guide](CONTRIBUTING.md).
