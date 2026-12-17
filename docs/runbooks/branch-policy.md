# Branch policy

What protects `main`, why the rules exist, who may bypass them, and how to ask
for an exception.

## What the rules are

`main` is protected by the `main-protection` ruleset, stored as code in
`.github/rulesets/main.json`:

- **Pull request required** — one approving review from someone other than the
  author, all review threads resolved, and the last push approved.
- **Required status checks** — `verify` and `pr-title` must pass on the head
  commit before merge.
- **Conventional commits** — every commit message must match
  `^(feat|fix|refs|docs|test|chore|perf|ci)(\(.+\))?: .{1,72}$`.
- **No force pushes, no deletions** — history on `main` is append-only.

A second ruleset, `hotfix-track` (`.github/rulesets/hotfix.json`), protects
`hotfix/**` with `non_fast_forward`. It does not relax the rules on `main`:
rulesets aggregate, and the most restrictive rule wins.

Rulesets cannot express "only these teams may push", so classic branch
protection (`.github/rulesets/main-branch-protection.json`) adds a push
restriction: only `team-platform` may push to `main`.

## Why they exist

A senior engineer pushed straight to `main` and broke the build. A rule that
lives in the platform holds under deadline pressure; a rule that lives in
people's habits does not. Rulesets apply to administrators too, so there is no
quiet `--admin` way past them.

## Who may bypass them

Nobody by default. The only exemptions are the actors listed in the ruleset's
`bypass_actors`. The `main` ruleset lists the teammate simulator account
(`Merlin-Song`) with `bypass_mode: pull_request`: that actor may merge a pull
request without meeting the pull request requirements, and every bypass is
recorded in the audit trail. A bypass actor cannot push directly to `main`.

## What we observed while applying them

- **Ruleset API shape.** The ruleset API rejected the abbreviated rule
  parameters (`pull_request` and `required_status_checks`) with `422 data
matches no possible input`. `.github/rulesets/main.json` carries the full
  parameter objects the API accepts: `dismiss_stale_reviews_on_push: false`,
  `require_code_owner_review: false`, `strict_required_status_checks_policy:
false` and `do_not_enforce_on_create: false`.
- **`--admin` cannot bypass a ruleset.** `gh pr merge --admin` on a pull
  request without its required approval is rejected with "Repository rule
  violations found".
- **The bypass list works, and is recorded.** With the teammate in
  `bypass_actors`, the teammate merged a throwaway pull request without an
  approving review. (`gh pr merge`'s client-side check reported that the base
  branch policy prohibited the merge; the merge API accepted it for the bypass
  actor.) The classic push restriction still applied: a bypass actor who is
  not allowed to push to `main` is rejected with "You're not authorized to
  push to this branch" until allowed through; the restriction was restored to
  `team-platform` only afterwards.
- **Aggregation.** A pull request from a `hotfix/...` branch into `main` is
  still subject to `main-protection`; the looser `hotfix-track` ruleset never
  relaxes it. Force-pushing to `hotfix/...` itself is rejected with "Cannot
  force-push to this branch".
- **Org-wide rulesets are Enterprise.** Creating an organization ruleset
  returns `403 Upgrade to GitHub Team to enable this feature.` The stand-in is
  `scripts/apply-rulesets.sh`, which applies one ruleset JSON to every
  repository it is given (it created `hotfix-track` on the sibling
  repositories).
- **The last pusher must not be the reviewer.** Under
  `require_last_push_approval`, an approval only counts when someone other than
  the account that pushed the latest commit approves it. Make sure git
  authenticates as your own account (`gh auth setup-git`): if a credential
  helper still has the teammate's credentials, git pushes as the teammate, and
  the teammate's own approval cannot satisfy the rule.

## How to request an exception

1. Open an issue describing what is blocked and why the normal path cannot
   clear it.
2. A repository administrator adds the account to `bypass_actors` with
   `bypass_mode: pull_request` for the shortest time that solves the problem.
3. Use the bypass to merge the pull request, and say in the pull request that
   the bypass was used.
4. Remove the actor from `bypass_actors` once the exception is over.

<!-- produced-by: Lab 05 — branch-rules -->
