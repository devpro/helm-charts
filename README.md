# Devpro Helm Charts

[![CI](https://github.com/devpro/helm-charts/actions/workflows/ci.yml/badge.svg)](https://github.com/devpro/helm-charts/actions/workflows/ci.yml)
[![PKG](https://github.com/devpro/helm-charts/actions/workflows/pkg.yml/badge.svg)](https://github.com/devpro/helm-charts/actions/workflows/pkg.yml)
[![GitLab Pipeline Status](https://gitlab.com/devpro-labs/automation/helm-charts/badges/main/pipeline.svg)](https://gitlab.com/devpro-labs/automation/helm-charts/-/pipelines)

This project provides:

- **Curated guides**: step-by-step instructions to install popular applications in a Kubernetes cluster with their official Helm charts.
- **Custom Helm charts**: a collection of charts for custom applications, and for third-party ones packaged for convenience.

🚀 The [Kube Workload Toolkit](https://kwt.devpro.fr/) is the place to start.

Contributions are welcome: see the [contributing guide](CONTRIBUTING.md).

## Usage

### From Helm CLI

```bash
# checks that Helm is installed
helm version

# adds the devpro repository, only needed once
helm repo add devpro https://devpro.github.io/helm-charts

# refreshes the repositories
helm repo update

# searches for a chart
helm search repo -l <package_name>

# installs a chart
helm install <package_name>
```

### From Argo CD

- Create a git repository for the Kubernetes definition files (GitOps approach)

```yaml
# wordpress/Chart.yaml
apiVersion: v2
name: wordpress
description: Helm chart for installing WordPress
type: application
version: 0.1.0
appVersion: 1.0.0
dependencies:
  - name: wordpress
    version: 0.1.1
    repository: https://devpro.github.io/helm-charts
```

- Create an application in Argo CD that refers to the git repository and the path of the folder

### From Fleet

- Create a git repository for the Kubernetes definition files (GitOps approach)

```yaml
# wordpress/fleet.yaml
defaultNamespace: sample-apps
helm:
  repo: https://devpro.github.io/helm-charts
  chart: wordpress
  version: 0.1.1
  releaseName: wordpress
```

- Create a `GitRepo` that refers to the git repository and the path of the folder

### From Rancher

- Open the cluster
- In **Apps > Repositories**, click **Create**, enter `https://devpro.github.io/helm-charts` as **Index URL**, then click **Create**
- In **Apps > Charts**, select a chart and install it

## Samples

GitOps:

- [DevOpsDays Geneva 2023](samples/gitops/devopsdays-geneva-2023/README.md)
- [SUSE Exchange Paris 2023](samples/gitops/suse-exchange-paris-2023/README.md)
