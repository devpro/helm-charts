# OWASP WebGoat Helm Chart

This Helm chart deploys [WebGoat Web Application](https://owasp.org/www-project-webgoat/), for container security workshops.

## Architecture

- **WebGoat**: the main application
- **WebWolf**: the companion application for the email and webhook exercises

## Quick Start

Add the chart repository:

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm repo update
```

Create the `values.yaml` file to override [default values](values.yaml).

Install the chart:

```bash
helm upgrade --install webgoat devpro/webgoat -f values.yaml --namespace webgoat --create-namespace
```

## Uninstall

```bash
helm uninstall webgoat -n webgoat
kubectl delete namespace webgoat
```

## Going further

Check the [contribution guide](CONTRIBUTING.md).

---
> ⚠️ **FOR WORKSHOP USE ONLY**: this application is intentionally vulnerable and must never be exposed to the internet.
