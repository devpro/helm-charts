# Helm chart for Devpro Keeptrack

This is the official Helm chart of [Keeptrack](https://github.com/devpro/keeptrack).

## Getting started

Start with the [documentation](https://kwt.devpro.fr/custom-charts/keeptrack.html).

## Usage

Add the [Helm](https://helm.sh) repository:

```bash
helm repo add devpro https://devpro.github.io/helm-charts
helm repo update
```

Create the `values.yaml` file to override [default values](values.yaml).

Install the application:

```bash
helm upgrade --install keeptrack devpro/keeptrack -f values.yaml --create-namespace --namespace keeptrack
```

Uninstall the chart and delete its namespace:

```bash
helm delete keeptrack
kubectl delete ns keeptrack
```

## Configuration

[values.yaml](values.yaml) holds the full list of settings.

Two settings are mandatory:

- `webapi.db`: the MongoDB connection.
- `firebase`: the authentication configuration.

The main optional settings are:

- `webapi.referenceData`: the API keys of the providers that enrich movies, TV shows, video games, books and albums with posters, synopsis, cast and episodes.
- `opentelemetry.endpoint`: the OTLP endpoint that receives the traces, metrics and logs of both applications, such as an OpenTelemetry Collector.
- `security.hardened.enabled`: the container settings for platforms that mandate the "restricted" Pod Security Standard.
  The containers then run with a read-only root filesystem, no Linux capability and the default seccomp profile.
  It is off by default, and needs a validation in a non-production environment first.

## Scaling & high availability

Both applications support several replicas with any ingress: they need neither sticky sessions nor cookie affinity.

### Web API

`webapi` keeps no state between two requests, so `webapi.replicaCount` can be raised without any other setting.
The image must be recent enough to store its background jobs in MongoDB.

- Any replica can report the progress of a background job, because MongoDB stores it.
- One replica at a time runs the daily sync of the reference data, because MongoDB holds a lease.
  More replicas therefore never multiply the calls to the providers.

### Blazor application

`blazorapp` needs `blazorapp.dataProtection.enabled: true` above one replica, with a MongoDB connection, typically the same Secret as `webapi.db`.
This setting shares the key that encrypts the login cookie.
Without it, a replica cannot read the cookie of another one, and users are logged out at random.
It is also useful with one replica, because sessions then survive a Pod restart.

Each browser session uses one long-lived WebSocket, so it stays on the same Pod by itself.
The ingress only has to support WebSockets, as Cloudflare tunnels and the common ingress controllers do.

### Known limitation

A Blazor Server session lives in the memory of one Pod, and this chart cannot change that.

- When the Pod stops, the browser reconnects to another one and reloads the page.
  No user data is lost, because the application saves each edit at once.
- More replicas add capacity and availability for new sessions, but they do not keep a session alive when its Pod stops.
- After a short network failure, the browser tries the replicas until it finds the right Pod.
  With a few replicas, this works within the default number of attempts.

## Development

Look at the [Contributing guide](CONTRIBUTING.md).
