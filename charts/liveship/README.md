# Liveship Helm Chart

This Helm chart deploys [Liveship](https://github.com/devpro/liveship), one platform for the infrastructure, the security posture and the code of an organization.
It runs the server and its background worker.
`values.yaml` documents every option.

## Requirements

The `ghcr.io/devpro/liveship` image is private.
The values must set `image.tag`, which has no default, and name a pull Secret in `imagePullSecrets`, here `ghcr-pull`:

```bash
kubectl create secret docker-registry ghcr-pull -n liveship \
  --docker-server=ghcr.io --docker-username=<github-user> --docker-password=<token-with-read:packages>
```

## Database

`database.type` sets `DB_TYPE`:

- `sqlite`, the default, runs one server Pod with the worker beside it.
  The database is the file `database.sqlite.path` (`SQLITE_PATH`), on the `persistence` volume.
- `mongodb` runs any number of server and worker replicas.

The MongoDB connection (`MONGODB_URI`) comes from `database.mongodb.uri`, `database.mongodb.existingSecret` or the bundled replica set (`mongodb.enabled=true`).
`database.mongodb.dbName` sets the database name (`MONGODB_DB`).
With `sqlite`, the application also receives this connection when it is set.

The chart does not render a combination that cannot work.

## Install

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm upgrade --install liveship devpro/liveship -f values.yaml --namespace liveship --create-namespace
```

`NEXTAUTH_SECRET` and `ENCRYPTION_KEY` are generated on first install and kept across upgrades.
With a GitOps tool (Argo CD, Flux), `auth.existingSecret` must be set, because the offline rendering generates new values on every sync.
A new `ENCRYPTION_KEY` makes the stored credentials unreadable.

The install notes give the `seed-admin` command, which creates the first admin, and the SQLite backup commands.

## Uninstall

```bash
helm uninstall liveship -n liveship
kubectl delete namespace liveship
```

The `<release>-auth` Secret holds the only `ENCRYPTION_KEY` that decrypts the stored credentials.
It needs a backup before the uninstall when the database is kept.
