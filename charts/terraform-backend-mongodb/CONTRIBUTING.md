# Contribution guide

## Update chart dependencies

Add the Bitnami Helm repository:

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update
```

Look for existing versions:

```bash
helm search repo -l mongodb --versions
```

Set the new version in `Chart.yaml`.

Update `Chart.lock`:

```bash
helm dependency update
```

## Validate on a test cluster

Create a `values.mine.yaml` file:

```yaml
dotnet:
  environment: Development
  enableScalar: true
  openTelemetry:
    enabled: false
ingress:
  enabled: true
  className: traefik
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
mongodb:
  enabled: true
  auth:
    rootPassword: admin
webapi:
  db:
    # connectionString comes from mongodb.auth.rootPassword above
    databaseName: tfbackend_beta
```

Install or update the application:

```bash
helm upgrade --install tfbackend . \
  -f values.yaml -f values.mine.yaml \
  --set webapi.host=tfbckmdb.console.$SANDBOX_ID.instruqt.io \
  --namespace tfbackend --create-namespace
```

Open the Scalar API reference in a browser:

```bash
echo https://tfbckmdb.console.$SANDBOX_ID.instruqt.io/scalar
```

Create the admin:

```bash
curl -O https://raw.githubusercontent.com/devpro/terraform-backend-mongodb/refs/heads/main/scripts/tfbeadm && chmod +x tfbeadm
MONGODB_KUBEDEPLOYNAME=deploy/tfbackend-mongodb \
  MONGODB_URI=mongodb://root:admin@localhost:27017/tfbackend_beta?authSource=admin \
  ./tfbeadm create-user admin admin123 dummy
```

The admin can now authenticate in the browser.

To debug:

- Forward the MongoDB port to view the database from Compass

    ```bash
    kubectl port-forward svc/tfbackend-mongodb -n tfbackend 27017:27017
    ```

- Open a shell in the MongoDB container

  ```bash
  kubectl exec -it deploy/tfbackend-mongodb -- bash
  ```
