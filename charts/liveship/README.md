# Liveship Helm Chart

Helm chart for [Liveship](https://github.com/devpro/liveship), one platform for an organization's infrastructure, security posture, and code.
It deploys the server and its background worker.
`values.yaml` documents every option.

## Requirements

The `ghcr.io/devpro/liveship` image is private: set `image.tag`, which has no default, and create a pull secret for `imagePullSecrets: [{name: ghcr-pull}]`.

```bash
kubectl create secret docker-registry ghcr-pull -n liveship \
  --docker-server=ghcr.io --docker-username=<github-user> --docker-password=<token-with-read:packages>
```

## Database

`database.type` sets `DB_TYPE`, `sqlite` by default.

- `mongodb`: `MONGODB_URI` from `database.mongodb.uri`, `database.mongodb.existingSecret` or `mongodb.enabled=true` (bundled replica set), and `MONGODB_DB` from `database.mongodb.dbName`.
  Any number of server and worker replicas.
- `sqlite`: `SQLITE_PATH` from `database.sqlite.path`, on the `persistence` volume, with one server Pod and the worker beside it.
  A MongoDB connection set as above is passed as well.

The chart fails at render time on a combination that cannot work.

## Install

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm upgrade --install liveship devpro/liveship -f values.yaml --namespace liveship --create-namespace
```

`NEXTAUTH_SECRET` and `ENCRYPTION_KEY` are generated on first install and kept across upgrades.
Under GitOps (ArgoCD/Flux), set `auth.existingSecret`: offline rendering would rotate them on every sync, and a rotated `ENCRYPTION_KEY` makes stored credentials undecryptable.

The install notes give the `seed-admin` command creating the first admin, and the SQLite backup commands.

## Uninstall

```bash
helm uninstall liveship -n liveship
kubectl delete namespace liveship
```

The `<release>-auth` Secret holds the only `ENCRYPTION_KEY` that decrypts stored credentials: back it up first if the database outlives the release.
