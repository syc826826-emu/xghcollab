> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 06 — CI as the gate

**Scenario.** Nobody should merge code that doesn't build, lint, test and scan
clean. Also: there's a test that fails only sometimes, and it has been eroding
trust in CI.

**Estimated time:** 75 minutes
**Prerequisites:** Lab 05

## What you will practise

- Turning the baseline `ci.yml` into a real pipeline: a matrix, coverage,
  dependency audit, secret scan, job summary and commitlint.
- Required status checks — and the classic footgun (a check that is never
  reported blocks forever).
- Triage of a flaky test as a bug, not a nuisance.
- Running and linting workflows locally (`act`, `actionlint`, `zizmor`).
- Local commit hooks so the checks run before a push, not only in CI.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 1. Extend `.github/workflows/ci.yml` into the full pipeline

Add all of the following:

- a **matrix** over Node 24 and Node 22 — but with a **static job name**.
  GitHub reports a matrix job's check as `<job> (<values>)`, so a matrix leg
  named `verify` reports `verify (24)`, and a ruleset's required context
  `verify` then matches nothing: the pull request sits at "Expected — Waiting
  for status to be reported" forever. Give the job a static `name: verify` and
  let the matrix vary underneath it.
- **coverage** with the thresholds from `vitest.config.ts`;
- `pnpm audit --audit-level=high`, tolerating the one advisory the seed plants
  on purpose (`GHSA-xvch-5gv4-984h`, `minimist@1.2.5` — deliberately old so
  Lab 11 has a Dependabot pull request to open). Exclude that advisory by id;
  every other advisory must still fail the gate. Run `pnpm audit` before
  wiring the gate and note every advisory you see — registry data moves;
- a secret scan step (`gitleaks` or `trufflesecurity/trufflehog`);
- a **job summary** step using `GITHUB_STEP_SUMMARY`;
- a **commitlint** step — Lab 01 told you the message "will be enforced twice …
  by commitlint in CI from Lab 06", so CI has to run it.

Give the jobs stable names — the merge gate refers to them by name.

### 2. Break it on purpose

Add a failing test, and a flaky test (one that depends on `Math.random()` or on
timing). Open a PR and watch the checks go red.

### 3. Wire the gate

Add the CI job names to the Lab 05 ruleset's `required_status_checks`. Observe
the merge button disabled with *"Expected — Waiting for status to be
reported."*

### 4. Understand required-check semantics

Test both sides of the classic footgun: a required check that is *never
reported* blocks forever, while a check that is *skipped* usually does not.
Rename a job so the required context no longer matches, watch the PR become
permanently unmergeable, then fix it.

### 5. Triage the flake

Diagnose it properly — a flaky test is a bug, not a nuisance. Fix it, and record
the diagnosis in `docs/runbooks/flaky-test-triage.md` ending with:

```html
<!-- produced-by: Lab 06 — ci-gate -->
```

### 6. Run it locally with `act`

```bash
act -j verify -P ubuntu-latest=nektos/act-environments-ubuntu:24.04
```

Note the Windows/Docker path-mapping caveats. `act` is for *debugging*; CI
remains the source of truth.

### 7. Lint the workflow itself

Run `actionlint` (see the toolchain table for how to install it — the npm
package of that name has no binary). Fix what it finds. Then run
`uvx zizmor .github/workflows/` (or install `zizmor` with `pip`) and fix the
security findings, notably unpinned actions: pin third-party actions to a
commit SHA.

### 8. Commit hooks

Add `lefthook` so the same lint and format checks run before a commit, not only
in CI. Add `commitlint` so a non-conventional message fails locally.

## Success criteria

- `.github/workflows/ci.yml` on `main` contains a matrix, a coverage step, an
  audit step and a secret-scan step.
- The ruleset's `required_status_checks` lists the CI job contexts.
- A workflow run for `main` has concluded `success`.
- `docs/runbooks/flaky-test-triage.md` exists with a
  `<!-- produced-by: Lab 06 — ci-gate -->` footer.

Check your work:

```bash
bash curriculum/labs/06-ci-gate/verify.sh
```

## What this solves

*Enforceability*, and the "nobody has to remember" pain point. Quality stops
depending on which developer happened to run the right commands before pushing.

## Enterprise reality

GHE adds larger runners, self-hosted runner fleets with custom labels and
autoscaling, Actions OIDC for short-lived cloud credentials, and required
workflows in rulesets.

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
