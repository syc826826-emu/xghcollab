# Security incident runbook — a leaked credential

What to do when a secret — an API key, a token, a password — leaks: into a
commit, a pull request, a CI log, a release asset or a chat message.

## The rule: rotate first, then remove

**Assume the credential has already been harvested.** A public repository can
be cloned or scraped in seconds; a CI log or a shared terminal can be copied.
Deleting the commit does not un-leak the value, it only makes the audit trail
harder to read. Rotate first so the leaked value is worthless, then clean up
the repository. Doing it the other way round leaves a live credential in the
wild for as long as the cleanup takes.

## 1. Rotate — the first minutes

1. **Revoke the credential at the provider.** Issue a replacement with the
   least privilege it needs and, where the provider supports it, a short
   expiry. An old key that is merely deprecated is not rotated.
2. **Move the new value into environment configuration**: GitHub Actions
   secrets or environment secrets, the deployment platform's secret store, or
   a local `.env` that is git-ignored. Never a literal in the repository.
   `.env.example` carries only the variable name and a placeholder value:

   ```dotenv
   LOG_LEVEL=info
   LEGACY_API_KEY=replace-with-your-legacy-api-key
   ```

3. **Update the consumers and redeploy** so they use the new value.
4. **Prove the old credential is dead**: call the provider with it and expect
   an authentication/authorization error (401/403).
5. **Check for use.** Read the provider's audit or usage logs for the
   exposure window. If the credential grants broad access (cloud keys,
   database passwords, personal tokens), revoke sessions and re-issue
   dependent secrets too.

## 2. Contain and assess

- Where did the alert come from? GitHub **secret scanning** (Security →
  Secret scanning), a **push protection** block, the `secret-scan` gitleaks
  job, osv-scanner, or a person.
- Record: which secret, where (repository, branch, commit, file, line), when
  it was introduced, for how long it was exposed, who could read it (public
  repository ⇒ everyone) and whether the logs show it was used.
- **If push protection blocked the push, the secret never reached GitHub.**
  Do not follow the "allow secret" bypass link. Drop the commit from the
  branch (for example `git reset --hard HEAD~1`), remove the literal, and push
  the clean history instead.
- If the secret did land, open an incident record immediately.

## 3. Remove the credential from the repository

Rotation is already done at this point. Now make the repository clean so the
same value cannot leak again.

1. Replace the literal with an environment read, e.g.
   `export const LEGACY_API_KEY = process.env.LEGACY_API_KEY;`.
2. Add the variable to `.env.example` with a placeholder. `.env` and
   `.env.*` are git-ignored; `.env.example` is the one allowed exception.
3. **Unpushed commit:** drop it from history (`git reset --hard HEAD~1`, or
   an interactive rebase for older commits) before pushing.
4. **Pushed to a scratch branch or pull request:** rewrite that branch,
   force-push it, and never merge it. Branch protection (`non_fast_forward`)
   on `main` deliberately rejects force-pushes: on a protected branch, land
   the removal as a normal reviewed pull request — remember the old value is
   already dead from step 1.
5. Search for other copies: `gitleaks detect --source . --no-banner` and
   `git log -S'<partial value>'`. Do not paste the secret into the search
   command in a shared shell history; use the alert URL or the commit sha.
6. Never put the secret in an issue, a pull request description, a commit
   message or a chat message when reporting the incident.

## 4. Notify and record

- Tell the security owner/on-call and, when relevant, the provider. Share
  the timeline, not the secret.
- In the incident record: what leaked, where, the exposure window, when it
  was rotated, what the provider's audit log shows, and the pull request that
  removed it.
- After the fact: add a scanner rule or pattern for the class of mistake,
  keep push protection enabled, review `.gitignore`, and prefer least
  privilege and short-lived credentials.

## 5. Verify

- The secret scanning alert is closed as **revoked**; push protection is
  `enabled` (`gh api repos/$REPO_SLUG --jq .security_and_analysis`).
- `gitleaks detect --source . --no-banner` and the `secret-scan`, `semgrep`
  and `osv-scanner` CI jobs are green.
- The new credential exists only in environment configuration, not in git.

## SBOM and provenance during an incident

An SBOM turns "which of our services contained this vulnerable version?" into
a query. Generate one with `syft dir:. -o spdx-json > sbom.spdx.json` and
attach it to the release:

```bash
syft dir:. --source-name orders-api --source-version 0.1.1 -o spdx-json \
  > orders-api-v0.1.1-sbom.spdx.json
gh release upload v0.1.1 orders-api-v0.1.1-sbom.spdx.json --repo "$REPO_SLUG"
```

Then a vulnerability report (for example osv-scanner's
`GHSA-xvch-5gv4-984h` for `minimist@1.2.5`) can be matched against every
release's SBOM instead of guessing from lockfiles. Attestations/provenance
(the build workflow's identity and commit) answer the follow-up question:
"was this artifact built from the commit we think it was?"

## What we observed while applying Lab 11 (2026-12-21)

- **Push protection had to be turned on.** The hints say a public repository
  has it already, but `repos/$REPO_SLUG` reported
  `secret_scanning_push_protection.status: disabled`. It was enabled with a
  `PATCH repos/$REPO_SLUG` body
  `{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}`,
  which returned `enabled` for both.
- **The live block.** `git push -u origin lab/08-plant-secret` (commit
  `707f5ba`, which added `LEGACY_API_KEY = 'sk_live_TESTONLY…'` to
  `src/infra/config.ts`) was rejected by GitHub:

  ```text
  remote: error: GH013: Repository rule violations found for refs/heads/lab/08-plant-secret.
  remote: - GITHUB PUSH PROTECTION
  remote:     - Push cannot contain secrets
  remote:       —— Stripe API Key ————————————————————————————————————
  remote:        locations:
  remote:          - commit: 707f5ba46f4f7e1b2d5791ca78558babc7fb3630
  remote:            path: src/infra/config.ts:4
  ```

  The "allow secret" URL was not used.

- **Clean branch pushed.** `git reset --hard HEAD~1` removed the commit;
  `LEGACY_API_KEY = process.env.LEGACY_API_KEY` plus a `.env.example`
  placeholder were committed as `e8e40b7` and
  `git push -u origin lab/08-plant-secret` succeeded. `gitleaks detect
--source . --no-banner` locally: 96 commits scanned, no leaks found.
- **osv-scanner.** `osv-scanner scan source -r ./` (v2.8.0) against the
  pre-Dependabot lockfile found one critical advisory: `minimist 1.2.5`
  (`GHSA-xvch-5gv4-984h`, fixed in 1.2.6). Dependabot PR #28 bumped it to
  1.2.6 (merged `3b74d36`); the same scan on main then reported "No issues
  found". Dependabot's PR first failed `pr-title` and `branch-name`; PR #29
  taught both gates the `dependabot/*` branch and `chore(deps…): bump …`
  title shapes for `dependabot[bot]` only.
- **CodeQL vs Semgrep.** CodeQL (`javascript-typescript`, default query
  pack, 87 rules) analysed the unfixed PR merge commit and reported **0**
  results: it does not flag CSV injection or a `console.log`. That is the
  coverage lesson — the custom Semgrep rule did catch the console write:
  `semgrep scan --config .semgrep/ --error src/` reported 1 blocking finding
  at `src/application/exportReport.ts:11` and the new `semgrep` CI job failed
  on the first commit of PR #30 until the log line was removed. The second
  custom rule, `csv-export-unescaped-cells`, flags the raw
  `[...].join(',')` row on the old code and is clean once `csvCell` is used.
- **SBOM.** `syft dir:. -o spdx-json` produced an SPDX 2.3 document with 391
  packages; the `v0.1.1` tree's SBOM (323 packages) still lists
  `minimist 1.2.5`, which is exactly the incident query SBOMs are for.

<!-- produced-by: Lab 11 — supply-chain-security -->
