> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 11 — Supply chain and secrets

**Scenario.** Security review is a meeting on someone's calendar. Replace it
with something that runs on every commit.

**Estimated time:** 75 minutes
**Prerequisites:** Lab 01, Lab 08

## What you will practise

- **CodeQL** code scanning for JavaScript/TypeScript, and triaging the
  CSV-injection flaw it (or Semgrep) finds in `exportReport.ts`.
- **Dependabot** alerts and update pull requests, and grouping rules.
- **Secret scanning push protection** — a live rejected push.
- `osv-scanner`, `gitleaks` and a custom **Semgrep** rule wired into CI.
- An **SBOM** with `syft`, and what it answers during an incident.
- The incident runbook: rotate first, then remove.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

Land the deliverables of this lab through a reviewed pull request, as every
lab does.

### 1. Enable and run CodeQL

CodeQL for JavaScript/TypeScript is free on public repositories. Add
`.github/workflows/codeql.yml`:

```yaml
name: CodeQL
on:
  push:
    branches: [main]
  pull_request:
  schedule:
    - cron: '17 4 * * 1'
permissions:
  contents: read
  security-events: write
jobs:
  analyze:
    name: analyze
    runs-on: ubuntu-latest
    permissions:
      security-events: write
      packages: read
      actions: read
      contents: read
    steps:
      - uses: actions/checkout@v4
      - uses: github/codeql-action/init@v3
        with:
          languages: javascript-typescript
      - uses: github/codeql-action/autobuild@v3
      - uses: github/codeql-action/analyze@v3
```

Triage whatever it finds — in particular the **CSV-injection** flaw in
`src/application/exportReport.ts` — the seed's `toCsv` carried the flaw, and
Lab 01 copied the unsafe pattern into `exportOrderCsv`.

**If CodeQL does not flag it**, that is itself the lesson: coverage differs by
engine, which is why teams run more than one. Write the Semgrep rule in task 5
to catch it deterministically, and fix the flaw:

```ts
const RISKY_PREFIX = /^[=+\-@]/;
function csvCell(value: string): string {
  const safe = RISKY_PREFIX.test(value) ? `'${value}` : value;
  return /[",\n]/.test(safe) ? `"${safe.replace(/"/g, '""')}"` : safe;
}
```

Add a test that fails without the fix — a `customerId` of
`=cmd|'/c calc'!A1` and one of `Acme, Inc.`.

### 2. Dependabot

Enable it:

```bash
gh api --method PUT "repos/$REPO_SLUG/vulnerability-alerts"
```

It will open a PR for the outdated dependency (`minimist@1.2.5`, the advisory
planted in the seed). Review it, run it, merge it. Then configure
`.github/dependabot.yml` with a weekly schedule and grouping rules. Note that
`dependabot.yml` was seeded in Task 2.2 — extend it, and make sure the grouping
produces the behaviour you want.

### 3. Secret scanning push protection — live

Push the hardcoded credential planted in Lab 08. On the scratch branch from
Lab 08:

```bash
git switch lab/08-plant-secret
git push -u origin lab/08-plant-secret
```

**GitHub rejects the push.** This is the centrepiece of the lab: the policy
physically prevents the mistake, rather than a checklist reminding you not to
make it.

Then remove the credential from the commit history of that scratch branch (for
example `git reset --hard HEAD~1`), move the credential into environment
configuration (read it from an environment variable in `src/infra/config.ts`),
commit a `.env.example` showing the variable name with a placeholder value,
and push successfully:

```bash
git reset --hard HEAD~1
# edit src/infra/config.ts to read the key from the environment; add .env.example
git add src/infra/config.ts .env.example
git commit -m "fix: read the legacy API key from the environment"
git push -u origin lab/08-plant-secret
```

If a push carrying the secret ever *succeeds*, the lab has failed — remove the
string immediately and report it.

### 4. Add `osv-scanner` and `gitleaks` to CI

Run them locally first:

```bash
osv-scanner scan source -r ./
gitleaks detect --source . --no-banner
```

Fix whatever they find, then add both as steps in `.github/workflows/ci.yml`.

### 5. Add a custom Semgrep rule

Write a rule for something the built-in scanners do not cover — for example,
"no `console.log` left in `src/application/`":

```yaml
# .semgrep/no-console-in-application.yml
rules:
  - id: no-console-in-application
    message: console.log must not be used in application code.
    severity: ERROR
    languages: [typescript, javascript]
    paths:
      include:
        - "src/application/**"
    pattern: console.log(...)
```

The seed's `exportReport.ts` already logs to the console (silenced for ESLint
with a disable comment — Semgrep does not honour eslint disable comments, which
is the point). Run the rule, wire it into `ci.yml`, and watch it fail on a
deliberate violation.

### 6. SBOM and provenance

Generate an SBOM with `syft` and attach it to the release:

```bash
syft dir:. -o spdx-json > sbom.spdx.json
```

Discuss what that gives an enterprise during an incident: "which of our
services contained this vulnerable version?" becomes a query.

### 7. Produce the artifact

Write `docs/runbooks/security-incident.md` — what you do when a secret *does*
leak. The order matters: **rotate first, then remove**, because assume it was
harvested. End it with:

```html
<!-- produced-by: Lab 11 — supply-chain-security -->
```

## Success criteria

- The CodeQL workflow exists on `main`; CI contains the `osv-scanner`,
  `gitleaks` and `semgrep` steps.
- A Dependabot PR was merged.
- A `.semgrep/` rule file exists.
- Secret-scanning push protection is enabled (and the push was rejected).
- The CSV-injection flaw is fixed and covered by a test.
- `docs/runbooks/security-incident.md` exists with a
  `<!-- produced-by: Lab 11 — supply-chain-security -->` footer.

Check your work:

```bash
bash curriculum/labs/11-supply-chain-security/verify.sh
```

## What this solves

*Enforceability*, in the dimension where "someone must remember" is most
dangerous.

## Enterprise reality

GHE adds the full GitHub Advanced Security suite, secret scanning across the
organization, dependency review on pull requests, push protection on private
repositories, immutable releases and artifact attestations.

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
