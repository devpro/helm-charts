# Contribution guide

## Update chart dependencies

1. Add the Bitnami chart repository:

    ```bash
    helm repo add bitnami https://charts.bitnami.com/bitnami
    helm repo update
    ```

2. Search for the latest version:

    ```bash
    helm search repo -l bitnami/mongodb --versions
    ```

3. Set the new version in `Chart.yaml`.

4. Update `Chart.lock`:

    ```bash
    helm dependency update
    ```

## Validate on a test cluster

Create the namespace and secrets:

```bash
kubectl create ns demo
kubectl create secret generic keeptrack-mongodb \
  --from-literal=mongodb-root-password='admin' \
  --namespace demo
kubectl create secret generic keeptrack-app \
  --from-literal=connectionstring='mongodb://root:admin@keeptrack-mongodb:27017/keeptrack?authSource=admin' \
  --from-literal=firebaseapikey='***' \
  --from-literal=firebaseauthdomain='***' \
  --from-literal=firebaseprojectid='***' \
  --from-literal=firebaseauthority='***' \
  --from-file=firebaseserviceaccount=./firebase-service-account.json \
  --from-literal=tmdbapikey='***' \
  --from-literal=rawgapikey='***' \
  --from-literal=discogstoken='***' \
  --from-literal=googlebooksApiKey='***' \
  --from-literal=omdbApiKey='***' \
  --from-literal=igdbClientId='***' \
  --from-literal=igdbClientSecret='***' \
  --namespace demo
```

Create a `values.mine.yaml` file:

```yaml
blazorapp:
  host: keeptrack.console.$SANDBOX_ID.instruqt.io

webapi:
  db:
    connectionStringSecretKeyRef:
      name: keeptrack-app
      key: connectionstring

firebase:
  auth:
    authoritySecretKeyRef:
      name: keeptrack-app
      key: firebaseauthority
  webApp:
    apiKeySecretKeyRef:
      name: keeptrack-app
      key: firebaseapikey
    authDomainSecretKeyRef:
      name: keeptrack-app
      key: firebaseauthdomain
    projectIdSecretKeyRef:
      name: keeptrack-app
      key: firebaseprojectid
  serviceAccountSecretKeyRef:
    name: keeptrack-app
    key: firebaseserviceaccount

webapi:
  referenceData:
    tmdb:
      apiKeySecretKeyRef:
        name: keeptrack-app
        key: tmdbapikey
    rawg:
      apiKeySecretKeyRef:
        name: keeptrack-app
        key: rawgapikey
    discogs:
      tokenSecretKeyRef:
        name: keeptrack-app
        key: discogstoken
    googlebooks:
      apiKeySecretKeyRef:
        name: keeptrack-app
        key: googlebooksApiKey
    omdb:
      apiKeySecretKeyRef:
        name: keeptrack-app
        key: omdbApiKey
    igdb:
      clientIdSecretKeyRef:
        name: keeptrack-app
        key: igdbClientId
      clientSecretSecretKeyRef:
        name: keeptrack-app
        key: igdbClientSecret

ingress:
  enabled: true
  className: traefik
  annotations:
    cert-manager.io/cluster-issuer: letsencrypt-prod

mongodb:
  enabled: true
  auth:
    existingSecret: keeptrack-mongodb
```

Review the generated manifest:

```bash
helm template keeptrack . -f values.yaml -f values.mine.yaml --namespace demo --debug > temp.yaml
```

Install or update the application:

```bash
helm upgrade --install keeptrack . -f values.yaml -f values.mine.yaml --namespace demo --create-namespace
```

Check the result:

```bash
kubectl get all -n demo
```

In Firebase, open the project, then **Authentication > Settings**, and add `keeptrack.console.$SANDBOX_ID.instruqt.io` to the authorized domains.

Open the web application in a browser.

Clean up at the end:

```bash
helm delete keeptrack -n demo
kubectl delete ns demo
```
