# Sales Portal

This guide shows how to deploy [Sales Portal](https://github.com/devpro/sales-portal) on a Kubernetes cluster.

## Repository

Add the **devpro** Helm repository:

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm repo update
```

## Configuration

Create the `values.yaml` file to override [default parameters](https://github.com/devpro/helm-charts/blob/main/charts/devpro-salesportal/values.yaml).

::: code-group

```yaml [Application settings]
dotnet:
  environment: Development
  enableSwagger: true
  enableOpenTelemetry: true
```

```yaml [MongoDB subchart]
mongodb:
  enabled: true
  auth:
    rootPassword: admin
adapter:
  db:
    connectionString: mongodb://root:admin@sales-portal-mongodb:27017/sales-portal?authSource=admin
    databaseName: sales-portal
data:
  db:
    connectionString: mongodb://root:admin@sales-portal-mongodb:27017/sales-portal?authSource=admin
    databaseName: sales-portal
```

```yaml [First admin]
adapter:
  access:
    initialAdmin:
      email: admin@my.domain
      passwordSecretKeyRef:
        name: salesportal-admin
        key: password
```

```yaml [EspoCRM]
adapter:
  crm:
    provider: EspoCrm
  espoCrm:
    url: https://crm.my.domain
    apiKeySecretKeyRef:
      name: salesportal-espocrm
      key: apiKey
data:
  enabled: false
```

```yaml [NGINX Ingress & cert-manager]
ingress:
  enabled: true
  className: nginx
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod
front:
  host: sales-portal.my.domain
adapter:
  host: crm-adapter.my.domain
data:
  host: crm-data.my.domain
```

:::

## Deployment

Create the Secret of the first admin password, when the values name it:

```bash
kubectl create secret generic salesportal-admin --from-literal=password=<password> -n sales-portal
```

Create the Secret of the EspoCRM API key, when the values select the EspoCrm provider.
The chart does not install EspoCRM, and the [contributing guide](https://github.com/devpro/sales-portal/blob/main/CONTRIBUTING.md#crm) of Sales Portal describes the API user it needs:

```bash
kubectl create secret generic salesportal-espocrm --from-literal=apiKey=<api-key> -n sales-portal
```

The chart creates the key that the CRM Adapter sends to the CRM Data API.
The admin signs in with the email and this password, then invites the other users from the **Users** page.

Install the application:

```bash
helm upgrade --install sales-portal devpro/sales-portal -f values.yaml -namespace sales-portal --create-namespace
```

## Optional checks

Open the Swagger page in a browser, when it is enabled (`<url>/swagger`).

Forward the MongoDB port for local access:

```bash
kubectl port-forward service/sales-portal-mongodb 27017:27017 -n sales-portal
```

Use MongoDB Compass to look at the database.

## Clean-up

Uninstall the application and delete the namespace:

```bash
helm delete sales-portal -n sales-portal
kubectl delete ns sales-portal
```
