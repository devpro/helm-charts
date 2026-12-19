# helm-charts: agent context

## What this is

A collection of Helm charts published as a chart repository at `https://devpro.github.io/helm-charts`, alongside a VitePress documentation site.
Charts cover both custom applications maintained by devpro and third-party applications packaged for convenience.

Target platform is Linux with Docker, including WSL2, and `bash`.

## Repository layout

- **`charts/`**: the source of every chart, one directory per chart.
  [Helm Chart Releaser](https://github.com/helm/chart-releaser) supports neither multiple chart directories nor nested levels, so every chart lives directly under `charts/` and nowhere else.
- **`docs/`**: the VitePress site, with application guides in `docs/application-guides` and custom chart documentation in `docs/custom-charts`.
- **`e2e/`**: the Playwright tests of the site, which go through the page objects of `e2e/pages`.
- **`samples/`**: example manifests and values.
- **`scripts/`**: helper scripts, including `add_helm_repo.sh` which adds the dependency repositories the charts need.

## Common commands

```bash
helm lint charts/<chart>                                                  # lint one chart
helm template myapp charts/<chart> -f values.yaml --namespace myns        # render the manifests
helm upgrade --install myapp charts/<chart> -f values.yaml --namespace myns --create-namespace
kube-linter lint charts --config .kube-linter.yaml                        # the check CI runs
scripts/validate_charts.sh [charts/<chart>]                               # validate the rendered manifests with kubeconform
untt charts/<chart>                                                       # run the chart unit tests (helm-unittest binary)
npm run docs:dev                                                          # serve the documentation site
npm test                                                                  # build the documentation site and check its pages and links
npm run test:e2e                                                          # test the built site in Chromium (Playwright), after npm test
```

## Releasing a chart

A chart is published when its `version` in `Chart.yaml` changes on `main`, so a change to any chart file needs a version bump in the same commit or nothing is released.
`version` is the chart's own version and `appVersion` is the version of the packaged application: they move independently.
Where a chart pins an image tag in `values.yaml`, that tag and `appVersion` must be updated together.

## Conventions

- Chart values are documented with `# --` comments above the key, which is the helm-docs annotation form.
- A chart that packages a devpro application keeps its values structure close to the application's configuration keys, so that a setting can be traced from `values.yaml` to the environment variable it becomes.
- CI runs `kube-linter` over `charts/` with `.kube-linter.yaml`, and `ct lint` over the charts changed against `main`.
- CI renders every chart with each of its `ci/*-values.yaml` files and validates the manifests with kubeconform, so a chart that needs values to render has a `ci/` directory.
- Unit tests of a chart live in its `tests/` directory as helm-unittest suites, listed in its `.helmignore` so they are not packaged.
  Exclusions belong in `.kube-linter.yaml` with a comment saying why.
- Markdown and YAML are linted in CI through `.markdownlint-cli2.yaml` and `.yamllint.yaml`.
- Files carrying real values for a local deployment are named `values.mine.yaml` and are gitignored, so they are never edited or committed.

## Working rules

- **Every command runs in the foreground, and the agent waits for it.**
  No background command, no subagent, no fork, no parallel task, even for a long command, research or a read-only investigation.
- **The machine is left as it was found, apart from the intended changes.**
  What a check creates, a container, a process, a worktree, a scratch file, is removed whether it passes or fails.
- Linters are never run by an agent, and never imitated by hand: no `markdownlint`, no `yamllint`, no rewrapping a paragraph so a tool is quieter.
  The pipeline runs them, and the owner decides about every finding.
  Test commands are not linters.
- `neatmd` is a formatter, not a linter.
  If installed, as the npm package or in `~/repos/neatmd` (`node ~/repos/neatmd/bin/cli.js`), it runs with `--check` on every changed Markdown file,
  and each change it proposes is read: a right one is kept, a wrong one is reported as a neatmd issue instead of applied.
- Preserve existing comments and formatting when editing a file.
- If installed, the IstarCI daemon runs the pipeline on every commit by itself, so an agent never starts a run.
  `istarci wait` waits for the run of `HEAD` and prints the log of each job that failed, and the `pre-push` hook gates a push on it.
- Test before code when applicable: a regression test is seen failing for the stated reason before the fix.
- Commit only when asked, and **never push**.
  A commit goes on the current branch, and a feature branch is created only when a commit is asked for and the checkout is on `main`.
  A commit never names the agent (Claude, for example), so it has no `Co-Authored-By` line for it.
  Its first line is short and sums up the change, then an empty line, then the details.
- Shell scripts are `snake_case` and committed with the executable bit (`git update-index --chmod=+x`).
- Headers stay: short documentation still has sections.
- Documentation is as short as possible.

## Hard rules

- **A third-party container image is never run on this workstation.**
  No `docker run` and no `docker pull` of an image not published by Docker or by GitHub, scanners, linters and helper images included.
  A tool is installed as a local binary, and a tool with no local install path is left unwired and reported, never run from an image as a workaround.
  The images the repository already names, in `.istarci.yml`, a compose file or a task, were chosen by the owner and are the only exception.
- **Only GitHub Actions published by `github` or `docker` are used in workflows.**
  The reusable workflows and actions of `devpro/github-workflow-parts` are also allowed.
- **A tool is downloaded from its official release, and its SHA256 checksum is verified.**
  This holds for a workflow, a pipeline, a script and a Dockerfile, for every tool that no package manager of the runner or the image provides.
  An action outside the catalog becomes such an explicit download.
- **The tooling is bash and Node.js only.**
  A helper or a script is never written in Python.

## Writing style

Applies to Markdown, code comments, commit messages, command output, input descriptions, error messages and prose in scripts.

- **Natural, simple English, in the style of ASD-STE100.**
  Short sentences in the active voice, with common words.
- **A comment says why, not what, and the why is timeless.**
  The code says what it does.
  A comment records only what cannot be read off it: the failure it prevents, the constraint that made the obvious shape wrong, the alternative rejected and why.
  Never "used to", never "this replaced": a comment is not a conversation log.
- **A code comment starts with a verb and lower case, without a full stop when it is a single sentence.**
  "sets X for Y", "uses X, because Y", "does X, so that Y".
  Not "Read by X as Y, the Z being W".
- **One thought per line.**
  Every sentence starts on its own line, and a long one breaks at a clause boundary (after a comma, before "and" or "so"), never mid-clause.
  Lines follow `.editorconfig`: at most 180 characters, and 240 in Markdown.
- **No em dash, no en dash, nor a spaced hyphen standing in for one.**
  A colon, a comma, or a full stop.
- **No second person.**
  "The working tree", not "your working tree"; `<token>`, not `<your-token>`.
- Conventions are the repository's: a report states what the repository does, not what the reader asked for.
- `ini` is the fence language for `.properties` blocks, and `>` marks UI navigation, for example **Settings > General**.
