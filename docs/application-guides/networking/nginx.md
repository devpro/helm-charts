# NGINX Ingress Controller

This guide shows how to run [NGINX Ingress Controller](https://kubernetes.github.io/ingress-nginx/) ([GitHub](https://github.com/kubernetes/ingress-nginx/)) in a Kubernetes cluster.

## Configuration

This guide uses the official Helm chart:

- [values.yaml](https://github.com/kubernetes/ingress-nginx/blob/main/charts/ingress-nginx/values.yaml)

## Deployment

💡 The Kubernetes objects must be installed in the `ingress-nginx` namespace.

```bash
# adds Helm chart repository
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

# installs
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx --namespace ingress-nginx --create-namespace

# watches the service until it has a public IP, which takes time when the cloud provider creates a load balancer
kubectl get services -o wide -w ingress-nginx-controller --namespace ingress-nginx

# stores the IP address
NGINX_PUBLIC_IP=`kubectl get service -n ingress-nginx ingress-nginx-controller --output jsonpath='{.status.loadBalancer.ingress[0].ip}'`

# uninstalls
helm uninstall ingress-nginx -n ingress-nginx
kubectl delete ns ingress-nginx
```
