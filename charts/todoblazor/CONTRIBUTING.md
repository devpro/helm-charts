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

## Review the generated manifest

```bash
helm template todoblazor . -f values.yaml -f values.mine.yaml --namespace demo --debug > temp.yaml
```

## Validate on a test cluster

Create the Secret with the connection string:

```bash
kubectl create ns demo
kubectl create secret generic todoblazor-mongodb \
  --from-literal=mongodb-root-password='admin' \
  --namespace demo
kubectl create secret generic todoblazor-webapp \
  --from-literal=connectionstring='mongodb://root:admin@todoblazor-mongodb:27017/todoblazor?authSource=admin' \
  --namespace demo
```

Create a `values.mine.yaml` file:

```yaml
webapp:
  host: todoblazor.console.$SANDBOX_ID.instruqt.io
  db:
    connectionStringSecretKeyRef:
      name: todoblazor-webapp
      key: connectionstring
ingress:
  enabled: true
  className: traefik
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
mongodb:
  enabled: true
  auth:
    existingSecret: todoblazor-mongodb
```

Install or update the application:

```bash
helm upgrade --install todoblazor . -f values.yaml -f values.mine.yaml --namespace demo
```

Check the result in the namespace:

```bash
kubectl get pod,svc,deploy,rs,ingress,secret,pvc -n demo
```

Open the web application in a browser:

```bash
echo https://todoblazor.console.$SANDBOX_ID.instruqt.io
```

To debug:

- Forward the MongoDB port to view the database from Compass (with connection string "mongodb://root:admin@localhost:27017/todolist?authSource=admin")

  ```bash
  kubectl port-forward svc/todoblazor-mongodb -n demo 27017:27017
  ```

- Open a shell in the MongoDB container

  ```bash
  kubectl exec -it deploy/todoblazor-mongodb -n demo -- bash
  ```

Clean up at the end:

```bash
helm delete todoblazor -n demo
kubectl delete ns demo
```
