# Contributing

## Repository structure

`/charts` contains the source of custom Helm charts.

> [!NOTE]
> [Helm Chart Releaser](https://github.com/helm/chart-releaser) supports neither several chart directories nor nested levels, so every chart is directly in `/charts`.

`/docs` contains the source of the website, with two main parts:

- The guides that install popular applications (`/docs/application-guides`)
- The documentation of the custom charts (`/docs/custom-charts`)

## Custom Helm charts

### Check the manifest

Lint the chart:

```bash
helm lint
```

Generate the Kubernetes manifest:

```bash
helm template myapp . -f values.yaml --namespace myns > temp.yaml
```

### Deploy from sources

Install the application:

```bash
helm upgrade --install myapp . -f values.yaml --namespace myns --create-namespace
```

### Run the CI checks locally

<!--

Lint charts with [helm/chart-testing](https://github.com/helm/chart-testing) (with workaround described at [issue #464](https://github.com/helm/chart-testing/issues/464)):

```bash
docker run --rm -it --workdir=/data --volume $(pwd):/data quay.io/helmpack/chart-testing:v3.13.0 \
  /bin/sh -c "git config --global --add safe.directory /data ; ./scripts/add_helm_repo.sh ; ct lint --target-branch main"
```

> [!TIP]
> On Windows, a file with CRLF line endings counts as a difference that needs a version bump.
> List these files with `find charts/ -type f -exec file {} \; | grep CRLF`, then change their line endings, with VS Code for example.
> Check the content on `main` with `git show main:charts/nfs-ganesha/.helmignore | od -c`.

-->

Lint charts with [KubeLinter](https://docs.kubelinter.io/):

```bash
kube-linter lint charts --config .kube-linter.yaml
```

<!--
docker run --rm -it -v $(pwd):/workspace -w /workspace ubuntu:24.04 bash
-->

## Documentation website

### Static Site Generator

The website is built with [VitePress](https://vitepress.dev/) and:

- plugins: [VitePress Sidebar](https://vitepress-sidebar.cdget.com/)
- theme: [Catppuccin for VitePress](https://vitepress.catppuccin.com/)

Its files are in the `docs` folder, and its configuration is in [docs/.vitepress/config.mts](docs/.vitepress/config.mts).

### Local review

Install dependencies:

```bash
npm install
```

Run the website with:

```bash
npm run docs:dev
```

Build the website and check its pages, links, assets and search index, as the pipeline does:

```bash
npm test
```

Test the built website in Chromium, with the Playwright tests of the `e2e` folder:

```bash
npx playwright install chromium
npm run test:e2e
```

### Markdown tips

- Alerts

```md
> [!NOTE]
> Highlights information that users should take into account, even when skimming.

> [!TIP]
> Optional information to help a user be more successful.

> [!IMPORTANT]
> Crucial information necessary for users to succeed.

> [!WARNING]
> Critical content demanding immediate user attention due to potential risks.

> [!CAUTION]
> Negative potential consequences of an action.
```

- Containers

```md
::: info
This is an info box.
:::

::: tip
This is a tip.
:::

::: warning
This is a warning.
:::

::: danger
This is a dangerous warning.
:::

::: details
This is a details block.
:::
```

- [Markdown Extensions](https://vitepress.dev/guide/markdown)

## Run the pipeline locally

[IstarCI](https://github.com/devpro/istarci) runs the GitHub Actions pipeline in Docker before the push.
`istarci add` and `istarci install-hook` set it up for this repository.
