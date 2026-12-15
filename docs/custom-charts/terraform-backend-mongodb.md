# Terraform Backend MongoDB

This guide shows how to deploy [Terraform Backend MongoDB](https://github.com/devpro/terraform-backend-mongodb) on a Kubernetes cluster.

## Repository

Add the **devpro** Helm repository:

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm repo update
```

## Configuration

Create the `values.yaml` file to override [default parameters](https://github.com/devpro/helm-charts/blob/main/charts/terraform-backend-mongodb/values.yaml).

::: code-group

```yaml [Application]
dotnet:
  environment: Development
  enableScalar: true
  openTelemetry:
    enabled: false
```

```yaml [Ingress]
webapi:
  host: tfbackend.mydomain
ingress:
  enabled: true
  className: traefik # or nginx
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
```

```yaml [MongoDB (subchart)]
mongodb:
  enabled: true
  auth:
    rootPassword: admin
webapi:
  db:
    connectionString: mongodb://root:admin@tfbackend-mongodb:27017/tfbackend_beta?authSource=admin
    databaseName: tfbackend_beta
```

```yaml [Network policy]
networkPolicy:
  enabled: true
  ingressControllerNamespace: kube-system # or ingress-nginx
  ingressControllerPodSelector:
    app.kubernetes.io/name: traefik # or ingress-nginx
```

:::

## Deployment

Install the application:

```bash
helm upgrade --install tfbackend devpro/terraform-backend-mongodb -f values.yaml -namespace tfbackend --create-namespace
```

## Optional checks

Open the Scalar page in a browser, when it is enabled (`<url>/scalar`).

Forward the MongoDB port for local access:

```bash
kubectl port-forward service/tfbackend-mongodb 27017:27017 -n tfbackend
```

Use MongoDB Compass to look at the database.

## Clean-up

Uninstall the application and delete the namespace:

```bash
helm delete tfbackend -n tfbackend
kubectl delete ns tfbackend
```
