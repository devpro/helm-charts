# Helm chart for game 2048

This Helm chart installs Game 2048 on a Kubernetes cluster.

## Usage

[Helm](https://helm.sh) must be installed.

Install the application:

```bash
# adds the repository, only needed once
helm repo add devpro https://devpro.github.io/helm-charts

# refreshes the repositories
helm repo update

# installs or updates the chart
helm upgrade --install game-2048 devpro/game-2048 --create-namespace --namespace sample-apps
```

Uninstall the chart and clean-up the cluster:

```bash
helm delete game-2048
kubectl delete ns sample-apps
```
