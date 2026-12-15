# Helm chart for Devpro Sales Portal

This is the official Helm chart of [Devpro Sales Portal](https://github.com/devpro/sales-portal).

## Getting started

Start with the [documentation](https://kwt.devpro.fr/custom-charts/sales-portal.html).

## Usage

Add the [Helm](https://helm.sh) repository:

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm repo update
```

Create the `values.yaml` file to override [default values](values.yaml).

Install the application:

```bash
helm upgrade --install sales-portal devpro/sales-portal -f values.yaml --create-namespace --namespace sales-portal
```

Uninstall the chart and delete its namespace:

```bash
helm delete sales-portal
kubectl delete ns sales-portal
```

## Development

Look at the [Contributing guide](CONTRIBUTING.md).
