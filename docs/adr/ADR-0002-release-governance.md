# ADR 0002 — Release governance

- **Status:** Accepted
- **Date:** 2026-12-21
- **Lab:** Lab 12

## Context

An auditor asks four questions that span requirements, code, review, approval
and deployment: _who changed `src/domain/pricing.ts` in the last 90 days and
who reviewed it, was any gate bypassed and by whom, what reached `main`, and
which environment approval unblocked each production deployment?_ Until now
the answer lived in the GitHub UI and in memory. `scripts/audit-trail.sh`
reconstructs it from the REST API, and this ADR records the governance model
the answers describe.

The repository runs on the Free plan: there is no enterprise audit-log API and
no bypass-events endpoint. Bypasses therefore have to be inferred from what
the API does expose — a merged pull request with no approving review, and the
account in `merged_by` that pressed merge.

## Decision

Change is controlled by layered, machine-checked gates, and the only
deliberate overrides are recorded bypass paths:

- **Ruleset `main-protection`** (id 29785860, active, `~DEFAULT_BRANCH`):
  deletions and non-fast-forward pushes are blocked; a pull request needs one
  approving review, a code-owner review, review-thread resolution and approval
  of the last push; the required status checks are `verify`, `pr-title`,
  `audit`, `secret-scan`, `commitlint`, `codeowner-approval`, `branch-name`,
  `osv-scanner` and `semgrep`; commit messages must be conventional commits.
  Its only bypass actor is user `Merlin-Song` (id 370123384), bypass mode
  `pull_request`.
- **Ruleset `hotfix-track`** (id 29786607, active, `refs/heads/hotfix/**`):
  blocks non-fast-forward pushes on hotfix branches; no bypass actors.
- **Classic branch protection on `main`**: one approving review with code-owner
  review, and push/merge restricted to `team-platform`. `enforce_admins` is
  off, so a repository admin can still bypass it; the ruleset bypass actor
  does **not** bypass classic protection (Lab 09 finding).
- **CODEOWNERS**: `*` and `/docs/runbooks/`, `/labs/`, `/scripts/` belong to
  `team-platform`; `/src/domain/` belongs to `team-core`.
- **Environments**: `staging` has no protection rules; `production` requires a
  reviewer (`Merlin-Song`) and only accepts deployments from `main`.
- **Release pipeline** (`release.yml`): every push to `main` (and a manual
  dispatch) builds, deploys to staging automatically, then waits at
  `deploy-production` for the required reviewer. The approval or rejection is
  visible through the run's approvals endpoint; unapproved deployments never
  reach production.

Who can override what:

| Actor                   | How                                                                                                               | Scope                                                  |
| ----------------------- | ----------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------ |
| `syc826826` (org owner) | Repository admin; `enforce_admins` is off on classic protection; owns the rulesets/protection settings            | Everything, including editing the gates themselves     |
| `Merlin-Song`           | Ruleset bypass actor (`User 370123384`, mode `pull_request`); production environment required reviewer            | Ruleset rules on pull requests; production deployments |
| `team-platform`         | Only members of the team allowed to push/merge under classic protection                                           | Merge access, not a rule bypass                        |
| Nobody                  | `hotfix-track` non-fast-forward, ruleset deletion protection, required status checks when no bypass actor is used | —                                                      |

The emergency path is the hotfix path from `hotfix.md`: a `hotfix/<issue>-slug`
branch, a pull request, a **recorded** bypass merge by `Merlin-Song` (with the
classic protection lifted only for the duration of the merge when it blocks,
as in Lab 09), and a release cut from the hotfix branch. Rollback is the
calmer alternative in `rollback.md`. Every emergency action leaves a merged
pull request, a workflow run and a deployment record behind, which is what
makes it auditable after the fact.

## Audit answers (as of 2026-12-21)

Produced from `bash scripts/audit-trail.sh --since 90d` and
`--format json`:

1. **Pull requests that touched `src/domain/` in the last 90 days, and who
   approved each** (the default `--path src/domain/` filter):
   - #12 _[Lab 04] Fix the tax rounding_ (`src/domain/tax.test.ts`) — approved
     by `Merlin-Song`.
   - #18 _[Lab 06] CI as the gate_ (`src/domain/ciGate.test.ts`) — approved by
     `Merlin-Song`.
   - #19 _[Lab 07] Ownership is code_ (`src/domain/pricing.ts`) — approved by
     `Merlin-Song`.
   - #20 _[Lab 07] Code owner review request and gate proof_
     (`src/domain/pricing.ts`) — approved by `Merlin-Song`.
   - #25 _[Lab 09] Hotfix: accept lowercase region codes_ (`src/domain/tax.ts`,
     `src/domain/tax.test.ts`) — **no approving review**; merged by
     `Merlin-Song` through the recorded hotfix bypass.
2. **Merges that bypassed a rule, and who did it.** The heuristic (merged,
   zero approving reviews) returns five candidates; read them against the
   policy timeline:
   - **#13 _[Lab 04] Admin merge demo_** — merged by `syc826826` with admin
     rights under classic branch protection: the recorded admin-merge demo.
   - **#15 _[Lab 05] Ruleset bypass demo_** — merged by `Merlin-Song` through
     the ruleset bypass actor: the recorded bypass demo.
   - **#25 _[Lab 09] Hotfix: accept lowercase region codes_** — merged by
     `Merlin-Song` through the ruleset bypass actor (with classic protection
     lifted for the merge): the recorded hotfix bypass.
   - **#3 _[Lab 01] Export order report as CSV_** — merged by `syc826826`
     before review gates existed: a candidate by the heuristic, not a bypass
     of any rule in force at the time.
   - **#1 _Lab 00 drill: teammate branch_** — merged by `Merlin-Song` before
     any ruleset existed: candidate only.
     The heuristic cannot tell "pre-policy" from "bypassed"; the ADR records
     which is which so the next auditor does not have to guess.
3. **What reached `main`, and which environment approval unblocked each
   production deployment.** The merged pull requests, commits, workflow runs
   and deployments are listed by the script. Every `release.yml` run in the
   window was pushed to `production` through an approval by `Merlin-Song`,
   except run `50248825338` (`workflow_dispatch` on `1a0ee9e`), which
   `Merlin-Song` **rejected**: that production deployment stayed failed while
   the staging deployment from the same run stayed successful. The nine
   release runs and their approvals are:

   | Run         | Commit    | Event             | Production approval     |
   | ----------- | --------- | ----------------- | ----------------------- |
   | 50754586037 | `77eb2f2` | push              | approved by Merlin-Song |
   | 50743748249 | `3b74d36` | push              | approved by Merlin-Song |
   | 50742477232 | `78bf0ad` | push              | approved by Merlin-Song |
   | 50270618974 | `c8fbdce` | push              | approved by Merlin-Song |
   | 50263624013 | `ddfe9a5` | push              | approved by Merlin-Song |
   | 50262335946 | `fa4ade8` | push              | approved by Merlin-Song |
   | 50251004319 | `9857575` | push              | approved by Merlin-Song |
   | 50248825338 | `1a0ee9e` | workflow_dispatch | rejected by Merlin-Song |
   | 50248337550 | `1a0ee9e` | push              | approved by Merlin-Song |

   Staging deployments required no approval (the `staging` environment has no
   protection rules); the script shows `- (no approval required)` for them.

## Consequences

- The audit trail is one command, not a week of Slack archaeology, and the
  same JSON output can feed a report or a dashboard.
- The bypass heuristic is a heuristic: the Free plan exposes no bypass event,
  so every merge without an approving review is a candidate and the policy
  timeline has to disambiguate. On GHE the audit log answers this directly.
- The script needs `repo` scope and makes one API call per pull request for
  its files, reviews and merge actor; that is fine at this repository's size
  and would need batching (GraphQL) at a larger one.
- Any new required check has to be added to `main-protection` as well as to
  `ci.yml`, or it is advisory only (done for `osv-scanner` and `semgrep` in
  Lab 11).

## Alternatives considered

- **Manual audit spreadsheets and screenshots.** Slow, error-prone and stale
  the moment a pull request merges; rejected in favour of the API.
- **Relying on the ruleset list endpoint alone.** It omits conditions, rules
  and bypass actors, so the script reads each ruleset by id; otherwise "who
  can bypass it" would be answered with blanks.
- **Treating every zero-approval merge as a bypass.** It would libel the
  pre-policy Lab 00/01 merges as bypasses; the ADR answers keep the
  distinction explicit.
- **A paid plan's audit-log streaming.** The right long-term answer for an
  enterprise, out of reach on the Free plan this curriculum runs on.

<!-- produced-by: Lab 12 — governance-drill -->
