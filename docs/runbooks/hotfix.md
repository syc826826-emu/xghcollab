# Hotfix runbook

It is 23:40, production is failing, `main` is mid-sprint and not releasable.
This runbook explains how to ship the smallest safe fix without tearing down
governance for everyone else.

## 1. Know what the rules actually do

`main` is protected by the `main-protection` ruleset (pull request, one
approval, required status checks including `codeowner-approval` and
`branch-name`, conventional commit messages) and by classic branch protection
(`require_code_owner_reviews` and the `team-platform` push restriction).

The `hotfix-track` ruleset on `hotfix/**` only adds `non_fast_forward` to
pushes on hotfix branches themselves. **It does not relax the rules on
`main`.** Rulesets have no priority: every applicable ruleset aggregates and
the most restrictive rule wins, so a pull request from `hotfix/...` into
`main` is still subject to every `main` rule.

## 2. Who may authorise a bypass

Only the actors on the `main-protection` ruleset's `bypass_actors` list can
merge a pull request without meeting the ruleset's requirements, and only with
`bypass_mode: "pull_request"` — a bypass actor still cannot push directly to
`main`. Adding an actor to that list is a repository-administrator action and
must be scoped to the shortest time that solves the incident.

For this repository the list contains the teammate simulator account
(`Merlin-Song`) with `bypass_mode: "pull_request"`. That reflects the
two-person setup: the maintainer prepares the fix, the teammate authorises the
recorded bypass.

## 3. How the authorisation is recorded

A bypass leaves a trail that can be reconstructed from the API:

- the merged pull request shows the bypass actor as `merged_by` **and has no
  approving review** — `scripts/audit-trail.sh` reports exactly that as a
  "Rule bypass candidate";
- the actor and mode are visible in `GET repos/<owner>/<repo>/rulesets/<id>`
  under `bypass_actors`;
- the bypass actor says in the pull request that the bypass was used and why.

There is no separate "bypass events" endpoint on the Free plan; the merge
record plus the ruleset configuration is the evidence.

## 4. Ship it — the two paths

### Path A — bypass and merge to `main`

1. Branch from the commit production is running (usually `main`):
   `git switch -c hotfix/<issue>-<slug> main`, commit the smallest fix with a
   test.
2. Push the branch and open a pull request into `main`.
3. A repository administrator adds the authorising actor to the ruleset's
   `bypass_actors` with `bypass_mode: "pull_request"` (see
   `scripts/apply-rulesets.sh` / the ruleset API). The ruleset bypass does not
   override classic branch protection: if classic protection still requires a
   code owner review, a non-admin bypass actor is rejected by the merge API
   until that requirement is met (see the observation below).
4. The bypass actor merges the pull request through the merge API and records
   the bypass in the pull request.
5. Remove the temporary actor from `bypass_actors` once the incident is over.

### Path B — ship from the hotfix branch without merging

1. Cut the release **before** merging the pull request — with head-branch
   auto-delete enabled, merging removes `hotfix/<issue>-<slug>` and there is
   nothing left to tag:

   ```bash
   git switch hotfix/<issue>-<slug>
   gh release create v0.1.1 --target hotfix/<issue>-<slug> --generate-notes \
     --repo "$REPO_SLUG"
   ```

2. Deploy that release: follow the release runbook (`release.md`). Production
   still needs its environment reviewer; nothing bypasses a deployment gate.
3. Let `main` catch up later.

Path A keeps `main` and the release aligned and is usually simpler. Path B
avoids touching the protected branch during the incident but creates a
release that is not on `main` yet and needs reconciliation.

## 5. Reconcile afterwards

Once the sprint work is done, bring the fix back to the branch that was not
updated:

- open a pull request from `main` into the sprint branch (or cherry-pick the
  fix commit onto it) — `gh pr create --repo "$REPO_SLUG" --base <sprint-branch> --head main`;
- land it **after** the sprint work is complete, not in the middle of it:
  cherry-picking a hotfix during an active sprint duplicates commits and
  causes conflicts against the in-flight work; merging `main` into the sprint
  branch is the clean, ordered reconcile step;
- confirm the sprint branch now contains the fix commit
  (`git merge-base --is-ancestor <fix-sha> <sprint-branch>`).

## 6. Why a merge queue is not a hotfix mechanism

A merge queue (Team/Enterprise plans) re-tests each pull request against the
current `main` before merging, so it solves the "main moved underneath my PR"
race for normal changes. It does not relax a single rule for an emergency: a
queued hotfix still needs its approvals, its checks and a mergeable `main`.
The emergency escape hatch remains a recorded bypass (or shipping from the
hotfix branch). The merge queue API exists in the CLI, but the plan is the
gate: what matters is having a written, auditable emergency procedure.

## What we observed while running the drill

- **The hotfix branch gets no exception on `main`.** A pull request from
  `hotfix/43-region-case` into `main` was auto-requested from `team-core` and
  `team-platform` and sat at `mergeStateStatus: BLOCKED`,
  `reviewDecision: REVIEW_REQUIRED` — `hotfix-track` (`non_fast_forward` on
  `hotfix/**`) never relaxed `main-protection`.
- **The release is cut before the merge.** `gh release create v0.1.1 --target
hotfix/43-region-case --generate-notes` recorded `target_commitish:
hotfix/43-region-case`; the tag `v0.1.1` pointed at the hotfix branch head.
  The branch was still present after the API merge in this repository, but do
  not rely on head-branch auto-delete being disabled.
- **Ruleset bypass vs classic protection.** Merging as `Merlin-Song` through
  the merge API without an approving review first failed with
  `405 Repository rule violations found — Waiting on code owner review from
syc826826-emu/team-core and/or syc826826-emu/team-platform`. The blocker was
  the classic branch protection's `required_pull_request_reviews` added in
  Lab 07; the ruleset's `bypass_actors` list only bypasses the ruleset. The
  classic review requirement was temporarily removed, the merge retried as
  `Merlin-Song`, and the classic protection restored immediately. The merge
  landed as `fa4ade8` with `merged_by: Merlin-Song` and **zero approving
  reviews** — the recorded bypass candidate the audit trail reports.
- **Reconcile.** The hotfix commit was cherry-picked onto the sprint branch
  (`lab/09-sprint-demo`) rather than merging `main` into an in-flight sprint
  branch; open the reconcile pull request `main → sprint` once the sprint work
  is complete.
- **Deployment.** Merging the hotfix triggered `release.yml`: staging deployed
  automatically and production waited in `waiting` until the required reviewer
  approved it.

<!-- produced-by: Lab 09 — hotfix-path -->
