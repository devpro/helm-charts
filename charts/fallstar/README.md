# Fallstar Helm Chart

This Helm chart deploys [Fallstar](https://github.com/devpro/fallstar), GitOps made easy.

## Quick Start

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm repo update
helm upgrade --install fallstar devpro/fallstar \
  --set image.repository=<registry>/fallstar \
  --set image.tag=<tag> \
  --namespace fallstar --create-namespace
```

The image is built from the `Dockerfile` of the Fallstar repository.
`ghcr.io/devpro/fallstar` is private, so `imagePullSecrets` must name a Secret of type `kubernetes.io/dockerconfigjson`.
This Secret holds a token with `read:packages`.

> **Tip:** Every option is documented in [values.yaml](values.yaml).

## Lost password

The reset command of the image generates a password, writes it to the database and prints it:

```bash
kubectl -n fallstar exec deploy/fallstar -- node --import tsx packages/server/src/reset-password.ts <username>
```

## Uninstall

```bash
helm uninstall fallstar -n fallstar
kubectl delete namespace fallstar
```

> **Note:** Deleting the namespace deletes the generated `<release>-auth` Secret and the data volume.

## Fallstar

`fallstar.yaml` describes the choices of a deployment (database, secrets, image pull, TLS) and the values each one implies, for [Fallstar](https://github.com/devpro/fallstar) itself.
To show the chart with these choices in the Fallstar store, add this Helm repository as a recipe source.
