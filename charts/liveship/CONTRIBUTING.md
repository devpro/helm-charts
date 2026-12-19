# Contribution guide

## Update chart dependencies

Add the Bitnami Helm repository:

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update
```

Look for existing versions:

```bash
helm search repo -l mongodb --versions
```

Set the new version in `Chart.yaml`.

Update `Chart.lock` and download the archive into `charts/`, which git ignores:

```bash
helm dependency update .
```

> [!NOTE]
> The Bitnami index redirects some downloads to `oci://registry-1.docker.io/bitnamicharts`, which can answer with a 401 for an old version.
> The archive can then be copied from the `charts/` directory of another chart with the same MongoDB version, such as keeptrack.

## Review the generated manifest

```bash
helm template liveship . -f values.yaml -f values.mine.yaml --namespace liveship --debug > temp.yaml
```

Run the unit tests of `tests/`, which cover the combinations that the chart refuses and the manifests of each `DB_TYPE`:

```bash
untt .
```

## Validate on a local cluster

Create the pull Secret of the registry first:

```bash
kubectl create secret docker-registry registry-pull -n liveship \
  --docker-server=<registry> --docker-username=<user> --docker-password=<token>
```

Create a minimal `values.mine.yaml` file, on SQLite:

```yaml
image:
  repository: <repository>
  tag: <tag>
imagePullSecrets:
  - name: registry-pull
```

Or on the bundled MongoDB replica set:

```yaml
image:
  repository: <repository>
  tag: <tag>
imagePullSecrets:
  - name: registry-pull
database:
  type: mongodb
mongodb:
  enabled: true
  auth:
    rootPassword: "change-me"
```

Install the application:

```bash
helm upgrade --install liveship . -f values.mine.yaml --namespace liveship --create-namespace
```

Follow the install notes to create the first admin and to open the application.

Check that:

- The sign-in works, which covers the database, `NEXTAUTH_SECRET` and `NEXTAUTH_URL` at once.
- The worker logs `lineage done`.
- On SQLite, the data is still there after `kubectl delete pod`.
