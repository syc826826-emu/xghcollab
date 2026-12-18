# Rollback runbook

What to do when a release is bad and has to be undone quickly, and how to
record it.

## Decide: roll forward or roll back

- **Roll forward (hotfix)** — the fastest option when the fix is small and
  well understood. Follow `hotfix.md`; the emergency path is a recorded bypass
  or a release cut from a `hotfix/...` branch.
- **Roll back** — undo the change first, then fix it calmly later. Prefer this
  when the blast radius is unclear or the fix will take more than minutes.

Never rewrite `main` history: the `main-protection` ruleset requires
`non_fast_forward` and deletion protection, so force-pushes are rejected.
Reverting creates a new commit instead.

## Roll back the code

1. Create a branch from `main`:
   `git switch -c fix/<issue>-rollback main`.
2. Revert the offending change. For a normal commit use
   `git revert <sha>`; for a merge commit use `git revert -m 1 <merge-sha>`
   (the `-m 1` keeps the `main` side of the merge).
3. Open a pull request into `main`, let CI and the normal review gate run,
   approve it and merge. If the bad release is still burning production, the
   hotfix path (bypass) is the emergency alternative.

## Roll back the deployment

Merging the revert to `main` triggers `.github/workflows/release.yml`: staging
deploys automatically and production stops at the `production` environment's
required reviewer. The reviewer approves only after confirming the revert
commit is the right one.

- Watch the run: `gh run list --repo "$REPO_SLUG" --workflow release.yml`.
- Approve or reject the pending production deployment as described in
  `release.md`.
- Confirm which commit is live and what its status is:

  ```bash
  gh api "repos/$REPO_SLUG/deployments?environment=production&per_page=5" \
    --jq '.[] | {id, sha: .sha[0:7], created_at, statuses_url}'
  gh api "repos/$REPO_SLUG/deployments/<deployment-id>/statuses" \
    --jq '.[] | "\(.state) \(.created_at)"'
  ```

- If a release was cut from a branch that is not `main` (the hotfix path),
  the tag stays on that branch's commit; reconcile the branch afterwards as
  described in `hotfix.md`.

## Verify and record

1. Confirm the production deployment bound to the revert commit succeeded
   (`success` is the newest deployment status) and the service is healthy.
2. Confirm staging and production agree on the same commit.
3. Say in the revert pull request what broke, which release or deployment was
   rolled back, and who approved the emergency actions. The merged pull
   request, the deployment history and the workflow run are the audit trail.
4. Publish a follow-up GitHub Release (or note the rollback in the next one)
   so nobody treats the rolled-back version as current.

<!-- produced-by: Lab 09 — hotfix-path -->
