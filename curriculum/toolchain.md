> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Toolchain

Every tool the curriculum uses, with an install command for Windows and for
macOS/Linux, the lab that needs it, and a fallback for when it cannot be
installed.

**The shell is part of the toolchain.** Every `curriculum/scripts/*.sh` file
and every lab's `verify.sh` is a Bash 4 script and runs under the Git Bash that
ships with Git for Windows. Always invoke one as `bash path/to/script.sh` — do
not rely on the executable bit, which git does not record on Windows, so
`./script.sh` works for one person and fails for the next. Nothing in the kit
needs WSL, and nothing in it needs a Linux container. See
[`PORTABILITY.md`](PORTABILITY.md).

## Required

Used by a lab; the lab is blocked without it.

| Tool                           | What it does                                                               | Lab              | Windows install                                                      | macOS/Linux install                                                  | Fallback                                                      |
| ------------------------------ | -------------------------------------------------------------------------- | ---------------- | -------------------------------------------------------------------- | -------------------------------------------------------------------- | ------------------------------------------------------------- |
| **Git for Windows (Git Bash)** | the shell every script in this kit runs under                              | All (Labs 00–12) | `winget install Git.Git`                                             | `brew install git`                                                   | run the kit in WSL2, or in the devcontainer                   |
| **Node.js 24**                 | the runtime the substrate is built on                                      | All (Labs 00–12) | `winget install OpenJS.NodeJS`                                       | `nvm install 24`                                                     | use the devcontainer (`.devcontainer/`)                       |
| **pnpm 10**                    | the package manager, and the lockfile's author                             | All (Labs 00–12) | `corepack enable && corepack prepare pnpm@10 --activate`             | `corepack enable && corepack prepare pnpm@10 --activate`             | `npm i -g pnpm@10`                                            |
| **jq**                         | extracts fields from the JSON `gh api` returns; every script depends on it | All (Labs 00–12) | `winget install jqlang.jq`                                           | `brew install jq`                                                    | use `gh --jq` instead of piping through jq                    |
| `gh`                           | the GitHub CLI — every API call in the kit goes through it                 | All (Labs 00–12) | `winget install GitHub.cli`                                          | `brew install gh`                                                    | the `gh` preinstalled in Codespaces, or in the devcontainer   |
| `act`                          | runs a GitHub Actions workflow locally                                     | Lab 06           | `choco install act`                                                  | `brew install act`                                                   | read the workflow; debug in CI instead                        |
| `actionlint`                   | lints workflow YAML                                                        | Lab 06, Lab 08   | `go install github.com/rhysd/actionlint/cmd/actionlint@latest`       | `go install github.com/rhysd/actionlint/cmd/actionlint@latest`       | `docker run --rm -v "$PWD:/repo" rhysd/actionlint:latest`     |
| `zizmor`                       | lints GitHub Actions workflows for security mistakes                       | Lab 06           | `pip install zizmor`                                                 | `pipx install zizmor`                                                | `uvx zizmor`                                                  |
| `gitleaks`                     | scans the history for secrets                                              | Lab 11           | `choco install gitleaks`                                             | `brew install gitleaks`                                              | `docker run --rm -v "$PWD:/repo" zricethezav/gitleaks:latest` |
| `osv-scanner`                  | scans the dependency tree against the OSV database                         | Lab 11           | `go install github.com/google/osv-scanner/v2/cmd/osv-scanner@latest` | `go install github.com/google/osv-scanner/v2/cmd/osv-scanner@latest` | `pnpm audit --audit-level=high`                               |
| `semgrep`                      | runs the custom rules Lab 11 writes                                        | Lab 11           | `pip install semgrep`                                                | `pipx install semgrep`                                               | `docker run --rm -v "$PWD:/repo" semgrep/semgrep:latest`      |
| `lefthook`                     | runs the git hooks the way CI runs them                                    | Lab 06           | `pnpm add -D lefthook`                                               | `pnpm add -D lefthook`                                               | git hooks via `core.hooksPath`                                |
| `commitlint`                   | enforces the conventional-commit rule                                      | Lab 05, Lab 06   | `pnpm add -D @commitlint/cli @commitlint/config-conventional`        | `pnpm add -D @commitlint/cli @commitlint/config-conventional`        | none needed — CI enforces it                                  |
| `changesets`                   | versions and changelogs the release                                        | Lab 08           | `pnpm add -D @changesets/cli`                                        | `pnpm add -D @changesets/cli`                                        | tag releases by hand                                          |

> **Where `go install` puts the binary.** `go install` writes to
> `$(go env GOPATH)/bin`. On Windows that is `%USERPROFILE%\go\bin`; on macOS
> and Linux it is `$HOME/go/bin`. It must be on `PATH` — check with
> `go env GOPATH` and add the `bin` directory to your shell profile. Never
> hard-code the path: it depends on the account, not on the repository.

## Recommended

Materially improves a lab, but the lab still works without it.

| Tool                                                | What it does                                                                  | Lab                 | Windows install                                                             | macOS/Linux install                      | Fallback                                                                     |
| --------------------------------------------------- | ----------------------------------------------------------------------------- | ------------------- | --------------------------------------------------------------------------- | ---------------------------------------- | ---------------------------------------------------------------------------- |
| `Renovate`                                          | alternative dependency-update bot that opens pull requests from a config file | Lab 11 (optional)   | `npm i -g renovate`                                                         | `npm i -g renovate`                      | Dependabot, configured in `.github/dependabot.yml`                           |
| `syft`                                              | generates a Software Bill of Materials for Lab 11                             | Lab 11              | `choco install syft`                                                        | `brew install syft`                      | `docker run --rm -v "$PWD:/repo" anchore/syft:latest dir:/repo -o spdx-json` |
| `cosign`                                            | signs and verifies artifacts and attestations                                 | Lab 11 (discussion) | `choco install cosign`                                                      | `brew install cosign`                    | rely on GitHub artifact attestations                                         |
| `sops` + `age`                                      | encrypts secrets in git and decrypts them at deploy time                      | Lab 11              | `choco install sops age`                                                    | `brew install sops age`                  | keep secrets in GitHub environment configuration                             |
| `delta`                                             | syntax-highlighted, side-by-side git diff pager                               | All (Labs 00–12)    | `winget install dandavison.delta`                                           | `brew install git-delta`                 | `git config --global core.pager "less -R"`                                   |
| `bat`                                               | `cat` with syntax highlighting and line numbers                               | All (Labs 00–12)    | `winget install sharkdp.bat`                                                | `brew install bat`                       | `less`                                                                       |
| `gh` extensions (`gh-dash`, `gh-skyline`, `gh-poi`) | dashboards and cleanup helpers built on `gh`                                  | Lab 03, Lab 12      | `gh extension install dlvhdr/gh-dash` (and likewise `gh-skyline`, `gh-poi`) | `gh extension install dlvhdr/gh-dash`    | use the GitHub web UI                                                        |
| GitHub Codespaces                                   | cloud development environments provisioned from `.devcontainer/`              | Lab 00 (optional)   | no install — use the browser                                                | no install — use the browser             | run locally with Git Bash                                                    |
| `gh` multi-account workflow                         | authenticated sessions for both the learner and the teammate                  | Lab 00              | `gh auth login` twice — once per account                                    | `gh auth login` twice — once per account | `GH_TOKEN="$(gh auth token --user "$TEACHME")"` for a single command         |

## Explore

Worth knowing about; not needed to complete the labs.

| Tool                 | What it does                                                    | Lab          | Windows install                          | macOS/Linux install                       | Fallback                                          |
| -------------------- | --------------------------------------------------------------- | ------------ | ---------------------------------------- | ----------------------------------------- | ------------------------------------------------- |
| Danger JS            | runs pull-request rules in CI (changelog, labels, size)         | Not required | `pnpm add -D danger`                     | `pnpm add -D danger`                      | write a custom GitHub Actions job, as Lab 07 does |
| `jj` (Jujutsu)       | Git-compatible version control with a different branch workflow | Not required | `winget install jj-vcs.jj`               | `brew install jj`                         | plain `git`                                       |
| `kustomize` / `helm` | manifest templating for Kubernetes deployments                  | Not required | `winget install Kubernetes.helm`         | `brew install helm`                       | out of scope — the labs deploy a tarball          |
| SonarQube            | static analysis and quality dashboard                           | Not required | download from sonarsource.com            | `brew install sonar-scanner`              | CodeQL and Semgrep in CI                          |
| `semgrep ci`         | Semgrep's hosted-rules CI mode with a findings feed             | Lab 11       | `pip install semgrep`, then `semgrep ci` | `pipx install semgrep`, then `semgrep ci` | `semgrep --config .semgrep/ src/`                 |
