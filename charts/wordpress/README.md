# WordPress

This Helm chart installs [WordPress packaged by Bitnami](https://bitnami.com/stack/wordpress/helm) ([GitHub](https://github.com/bitnami/charts/tree/main/bitnami/wordpress),
[Artifact Hub](https://artifacthub.io/packages/helm/bitnami/wordpress)).

## How to update the chart

```bash
# (only once) adds bitnami helm chart repository
helm repo add bitnami https://charts.bitnami.com/bitnami

# updates repository information
helm repo update

# lists available charts
helm search repo wordpress

# manual: update Chart.yaml with the latest version available
```

## How to deploy manually

```bash
# installs locally the related charts
helm dependency update

# checks the Kubernetes objects generated from the chart
helm template -f values.yaml \
  --namespace sample-apps . > temp.yaml

# gets ingress controller public IP
NGINX_PUBLIC_IP=`kubectl get service -n ingress-nginx ingress-nginx-controller --output jsonpath='{.status.loadBalancer.ingress[0].ip}'`

# applies the manifest (add "--debug > output.yaml" in case of issue)
helm upgrade --install -f values.yaml --create-namespace \
--set ingress.enabled=true \
--set ingress.ingressClassName=nginx \
--set ingress.selfSigned=true \
--set ingress.hostname=wordpress.${NGINX_PUBLIC_IP}.sslip.io \
--namespace sample-apps wordpress .

# checks the result
kubectl get all -n sample-apps

# if needed, deletes the chart
helm uninstall wordpress -n sample-apps

# manual: open https://wordpress.${NGINX_PUBLIC_IP}.sslip.io/ and https://wordpress.${NGINX_PUBLIC_IP}.sslip.io/wp-login.php
```

## How to get examples

- Use-case: Ingress (NGINX class with self-signed certificate) + WordPress password as secret + Azure storage class

```yaml
secrets:
  wordpressPassword:
    encryptedValue: xxx
wordpress:
  global:
    storageClass: azureblob-fuse
  wordpressUsername: myuser
  wordpressBlogName: "My Wordpress!"
  existingSecret: wordpress-credentials
  ingress:
    enabled: true
    ingressClassName: nginx
    hostname: wordpress.demo
    tls: true
    selfSigned: true
  mariadb:
    auth:
      rootPassword: "xxx"
      password: "xxx"
```

## How to troubleshoot

### MariaDB failing to start

- Check the compatibility of the storage class

### Empty website & incomplete template

- Read the logs of the Pod
- Increase `initialDelaySeconds` in `livenessProbe`, because the installation of WordPress can take several minutes (see [Issue #9563](https://github.com/bitnami/charts/issues/9563))

### Error 503

- Check that the `wordpress` Service exists
- Wait for the end of the installation when the probes are disabled
