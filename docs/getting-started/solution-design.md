# Solution design

## Cluster setup logic

- Create a Kubernetes cluster and get CLI access (download the `kubectl` configuration)
- Install and configure the add-ons
  - Install a certificate issuer ([cert-manager](../application-guides/security/cert-manager))
  - Create a storage class
  - Create an ingress controller ([NGINX](../application-guides/networking/nginx) or HAProxy)
  - Create a load balancer
  - Install the secret management ([Sealed Secrets](../application-guides/security/sealed-secrets))
  - Deploy a GitOps tool ([Argo CD](../application-guides/pipeline-orchestration/argo-cd) or Fleet)
- Set up the security ([NeuVector](../application-guides/security/neuvector))
- Install the observability ([OpenTelemetry](../application-guides/observability/opentelemetry-collector), [Grafana](../custom-charts/grafana-stack))
- Set up the continuous deployment
  - Configure the GitOps repositories, then deploy the backing services and the applications
