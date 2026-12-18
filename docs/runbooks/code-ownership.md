# Code ownership

Who owns which path in this repository, how ownership is enforced, and how to
request an exception.

## The map

Ownership lives in `.github/CODEOWNERS`. A team handle must name the
organization literally — a committed file cannot read a shell variable — and
`@syc826826-emu/team-core` only resolves because the repository belongs to the
`syc826826-emu` organization.

| Pattern           | Owner team                     | Who to ask                     | Why                                                  |
| ----------------- | ------------------------------ | ------------------------------ | ---------------------------------------------------- |
| `*` (default)     | `@syc826826-emu/team-platform` | the maintainer or the teammate | Everything not claimed by a more specific rule below |
| `/src/domain/`    | `@syc826826-emu/team-core`     | the maintainer or the teammate | Core money logic: pricing, discounts, tax            |
| `/docs/runbooks/` | `@syc826826-emu/team-platform` | the maintainer or the teammate | Operational documentation                            |
| `/labs/`          | `@syc826826-emu/team-platform` | the maintainer or the teammate | The training overlay (see the note below)            |
| `/scripts/`       | `@syc826826-emu/team-platform` | the maintainer or the teammate | The training overlay (see the note below)            |

**Why does `team-platform` have both accounts?** The workbook's team topology
puts only the maintainer account in `team-platform`. With `CODEOWNERS` active,
GitHub requires an approving review from the owner of every changed path, and
a pull request author cannot approve their own pull request — so a
`team-platform`-owned path (the default rule, `docs/runbooks/`, `.github/`)
could never be merged when the only member opened the pull request. The
teammate account was added to `team-platform` so the owning team has a second
reviewer.

**Why not `team-web`?** The workbook's template names
`@syc826826-emu/team-web` for `/labs/` and `/scripts/`. GitHub only accepts a
team in `CODEOWNERS` when that team has **write access to the repository**;
`team-web` is only on `web-app` (triage), so GitHub reported
`Unknown owner` for both lines in `GET /repos/.../codeowners/errors`. With an
error in the file GitHub auto-requested nobody at all. Until `team-web` is
granted write access here, the training-overlay paths stay with
`team-platform`.

**Last match wins.** The patterns are evaluated top to bottom and the last one
that matches a changed path supplies its owners. The default `*` rule claims
every path for `team-platform`, then `/src/domain/` overrides it for core money
logic. Proof: a pull request that touches both `src/domain/pricing.ts` and
`docs/runbooks/code-ownership.md` auto-requests `team-core` (for the pricing
change) as well as `team-platform` (for the runbook). If the ordering were the
other way round, the pricing change would resolve only to `team-platform`.

The file is read from the **base branch**. A pull request that adds
`CODEOWNERS` for the first time therefore does not get automatic review
requests from the file it is adding — the requests start with the next pull
request opened after the file is on `main`.

## How ownership is enforced

1. **Automatic review requests.** When a pull request changes a path with a
   code owner, GitHub adds the owning team to the Reviewers box. This is
   available on the Free plan. Observed on a pull request touching
   `src/domain/pricing.ts` and `docs/runbooks/code-ownership.md`: GitHub
   auto-requested `team-core` (for the pricing change) and `team-platform`
   (for the runbook).
2. **Classic branch protection — Require review from Code Owners.** Enabled on
   `main` in `.github/rulesets/main-branch-protection.json` alongside the
   `team-platform` push restriction (`require_code_owner_reviews: true`,
   `required_approving_review_count: 1`). On this public repository the Free
   plan accepted the setting: `PUT .../branches/main/protection` succeeded.
   The merge stays blocked until the owner of every changed path approves.
   GitHub resolves ownership per path with last-match-wins, so a pull request
   touching `src/domain/pricing.ts` (`team-core`) and
   `docs/runbooks/code-ownership.md` (`team-platform`) needs an approving
   review from each owning team; one team's approval left
   `reviewDecision: REVIEW_REQUIRED` while the other request was pending.
   Before any approval the pull request reports
   `mergeStateStatus: BLOCKED` and `reviewDecision: REVIEW_REQUIRED`; after
   the required reviews it becomes `CLEAN` and `APPROVED`. A pull request
   touching only `src/domain/pricing.ts` requests only `team-core` — proof
   that the later `/src/domain/` rule overrides the default `*` rule.
3. **The ruleset flag.** The workbook says
   `pull_request.require_code_owner_review` is the paid variant. Putting
   `require_code_owner_review: true` into the `main-protection` ruleset was
   **accepted** here (Free plan, public org repository), so the ruleset
   carries the flag too (`.github/rulesets/main.json`). The classic setting
   and the ruleset now agree.
4. **The `codeowner-approval` CI job (required status check).** The native
   setting checks _paths_, not _independence_. The job parses
   `.github/CODEOWNERS`, lists the files the pull request touched through the
   pull requests files API, resolves the last matching owner for each path,
   and passes only when an approving review came from an owner of a touched
   path who is **not the pull request's author**. It runs on
   `pull_request_review` events whose review is `approved`, so an approval
   turns the check green. Findings from building it:
   - Running it on `pull_request` as well left a failed `codeowner-approval`
     check run on the head commit before any review existed. That failed run
     kept the pull request `BLOCKED` even after later successful runs of the
     same check on the same commit; re-running the failed workflow run cleared
     it. Skipping the job until an approving review exists avoids the trap —
     the native review requirement already blocks the merge until then.
   - The workflow `GITHUB_TOKEN` cannot read organization team membership:
     `GET /orgs/{org}/teams/{team}/memberships/{user}` answers 404 for
     everyone (GitHub hides organization resources from the integration
     token), so the job cannot ask "is this reviewer in `team-core`?" directly.
   - Instead it uses GitHub's team review-request state. `CODEOWNERS` makes
     GitHub request the owning team, and the request disappears from
     `pulls/<n>/requested_reviewers` when a member of that team submits a
     review. A team that was requested (a `review_requested` timeline event)
     and is no longer pending therefore had a member review the pull request;
     combined with an approving review from someone other than the author,
     the check passes. When the token's timeline view does not expose the
     team requests, the script falls back to "owner teams that are no longer
     pending" (the `CODEOWNERS` auto-request covers every owner team).
   - `pull_request_review` is part of the workflow's `concurrency` group
     (`ci-${{ github.ref }}-${{ github.event_name }}`). With the old shared
     group, a review submitted while the push-triggered run was still going
     cancelled that run; its matrix leg was cancelled, the `verify` gate
     failed, and the pull request stayed blocked.
5. **The `branch-name` CI job (required status check).** The head branch must
   match `^(feat|fix|docs|chore|hotfix|lab)/[a-z0-9-]+$`. The `hotfix` and
   `lab` prefixes are part of the convention: the emergency path (Lab 09) and
   the curriculum's own branches depend on them.

## Why the "not the author" rule exists

GitHub will not let an author approve their own pull request, but the native
code-owner rule only asks whether the owning team's code has an approval on
record — it does not require the approving person to be independent of the
change being reviewed. A team member who is also the pull request's author is
still inside the owning team, so the approval can come from the same person's
team rather than from an independent reviewer. The `codeowner-approval` job
makes that requirement explicit: the approving reviewer must own a touched
path **and** must not be the pull request's author. That is the part the
platform cannot express at any plan level, which is why teams build it in CI.

## How to request an exception

1. Open an issue describing what is blocked and why the normal review path
   cannot clear it.
2. A repository administrator adds the account to the `main-protection`
   ruleset's `bypass_actors` list with `bypass_mode: "pull_request"` for the
   shortest time that solves the problem. The bypass only lets that actor
   merge a pull request without meeting the ruleset's requirements; it is
   recorded in the audit trail.
3. Merge with the bypass and say in the pull request that the bypass was used.
4. Remove the actor from `bypass_actors` once the exception is over. If the
   exception is a permanent ownership change, change `.github/CODEOWNERS`
   instead through a normal pull request.

<!-- produced-by: Lab 07 — ownership-codeowners -->
