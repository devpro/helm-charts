# Sidelab Helm Chart

This Helm chart deploys Sidelab, a self-hosted interactive lab platform.

## Quick Start

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm repo update
helm upgrade --install sidelab devpro/sidelab \
  --set image.repository=<launcher-repository> \
  --set image.tag=<tag> \
  --set launcher.labImage=<lab-repository>:<tag> \
  --namespace sidelab --create-namespace
```

> **Tip:** Every option is documented in [values.yaml](values.yaml).

## Upgrade to 0.1.13

The launcher runs as uid 1000, with no capability and a read-only root filesystem.
The `fsGroup` of the Pod makes the data volume writable, on the volume types that apply it.

A hostPath volume does not apply it (MicroK8s `microk8s-hostpath`, k3s `local-path`).
The files that a root launcher wrote there need `chown -R 1000:1000` on the node before the upgrade.

## Uninstall

```bash
helm uninstall sidelab -n sidelab
kubectl delete namespace sidelab
```

> **Note:** Deleting the namespace deletes the generated `<release>-auth` Secret and the data volume.

## Fallstar

`fallstar.yaml` describes the choices of a deployment (database, secrets, lab access, TLS) and the values each one implies, for Fallstar.
To show the chart with these choices in the Fallstar store, add this Helm repository as a recipe source.
