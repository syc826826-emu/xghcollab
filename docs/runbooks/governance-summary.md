# Governance summary — how change is controlled, and who can override it

One page for the auditor: the gates every change passes through on its way to
production, the exceptions, and where the evidence lives. The detailed record
is [ADR-0002](../adr/ADR-0002-release-governance.md).

## The normal path

1. **Branch.** Work happens on `feat/…`, `fix/…`, `docs/…`, `chore/…`,
   `hotfix/…` or `lab/…`; `branch-name` fails any other name (Dependabot
   branches are the one allowed exception).
2. **Pull request.** The title must start with `[Lab NN]` (`pr-title`), and
   commits must follow Conventional Commits (`commitlint` and the ruleset's
   commit-message pattern).
3. **Automated checks** — the nine required status checks of the
   `main-protection` ruleset:
   - `verify` — format, lint, typecheck, tests and coverage on Node 22 and 24;
   - `audit` — no high/critical dependency advisories;
   - `secret-scan` — gitleaks over full history;
   - `osv-scanner` — the lockfile against the OSV database;
   - `semgrep` — the custom rules in `.semgrep/`;
   - `branch-name`, `pr-title`, `commitlint`, `codeowner-approval`.
     CodeQL runs alongside them (its `analyze` check plus code scanning) on
     every pull request and on pushes to `main`.
4. **Review.** One approving review is required, from a code owner of every
   path the PR touches (`CODEOWNERS`: `team-platform` for `*`, docs and
   scripts; `team-core` for `/src/domain/`) who is not the author, and the
   approving review must come after the latest push. Unresolved review threads
   block the merge.
5. **Merge.** `main` also carries classic branch protection (one code-owner
   approval, merge restricted to `team-platform`), deletions and force-pushes
   are blocked, and merge commits/squashes/rebases are the only methods.
6. **Release.** A merge to `main` triggers `release.yml`: build, deploy to
   `staging` automatically, then `deploy-production`, which waits for the
   required reviewer on the `production` environment. Only `main` may deploy
   to production. The approver or rejecter is recorded on the workflow run.

## Who can override it

- **`syc826826`** — organization owner and repository admin. Classic branch
  protection has `enforce_admins` off, so an admin can bypass it; the owner
  can also edit or disable the rulesets and protection settings themselves.
- **`Merlin-Song`** — the only bypass actor on the `main-protection` ruleset
  (`User 370123384`, bypass mode `pull_request`): can merge a pull request
  past the ruleset's rules. The bypass does **not** bypass classic branch
  protection (Lab 09), and `Merlin-Song` is also the required reviewer for
  the `production` environment. This is the recorded emergency path.
- **`hotfix-track`** — blocks force-pushes on `refs/heads/hotfix/**`; no
  bypass actors. The hotfix path (`hotfix.md`) is a branch plus a recorded
  bypass merge, not a way around the audit trail.
- **Nobody else** — `team-platform` membership grants merge access, not a
  rule bypass.

## The emergency path

Cut a `hotfix/<issue>-slug` branch, open a pull request, let the checks run,
and merge through the recorded `Merlin-Song` bypass (lifting classic
protection only for the duration of the merge if it blocks). If shipping the
fix is riskier than undoing the change, follow `rollback.md` instead. In both
cases the pull request, the merge actor, the workflow run and the deployment
approval remain in the API history.

## Where the evidence lives

```bash
bash scripts/audit-trail.sh --since 90d                 # text report
bash scripts/audit-trail.sh --format json --since 90d   # machine-readable
bash scripts/audit-trail.sh --path src/domain/          # other paths
```

The script answers: merged pull requests and their reviews, PRs touching a
path and who approved them, the commits that reached `main`, deployments with
the environment approval that unblocked each one, environment approvals,
workflow runs, rulesets in force (with their bypass actors), and bypass
candidates (a merge with no approving review, attributed to `merged_by`). The
same facts are recorded in [ADR-0002](../adr/ADR-0002-release-governance.md).

<!-- produced-by: Lab 12 — governance-drill -->
