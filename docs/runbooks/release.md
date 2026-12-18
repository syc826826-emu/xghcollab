# Release runbook

What happens when code reaches `main`, how a release is approved, and what to
do at 2am when a production deploy is waiting (or was started by accident).

## How a release is triggered

- **Merging to `main`** triggers `.github/workflows/release.yml` (`push`).
- **A manual run** (`gh workflow run release.yml --ref main --repo "$REPO_SLUG"`)
  runs the same pipeline. This is also how a production deploy gets started
  by accident.

The pipeline has three stages:

1. `build` — install, typecheck, test, build, package the tarball
   `orders-api-<version>-<short-sha>.tar.gz` with its `sha256`, and upload it
   as the `release-tarball` workflow artifact.
2. `deploy-staging` — runs in the `staging` environment **automatically**
   (no approval). It downloads the artifact, checks the checksum, unpacks it
   and records a deployment.
3. `deploy-production` — runs in the `production` environment. That
   environment has a required reviewer and a branch policy that allows only
   `main`, so the job **stops in `waiting`** until a reviewer approves the
   pending deployment. Nobody can skip this gate from the workflow file.

## The environments

Both environments are stored as code under `.github/environments/` and
applied with the REST API:

```bash
gh api --method PUT "repos/$REPO_SLUG/environments/staging" \
  --input .github/environments/staging.json
gh api --method PUT "repos/$REPO_SLUG/environments/production" \
  --input .github/environments/production.json
# The branch policy names are a separate endpoint from the two booleans in
# deployment_branch_policy.
gh api --method POST "repos/$REPO_SLUG/environments/production/deployment-branch-policies" \
  -f name=main -f type=branch
```

`staging.json` is `{}` on purpose: the environments API rejects
`prevent_self_review` unless the environment has at least one required reviewer
(`422 Required reviewers must have at least one reviewer to set
prevent_self_review`), and staging needs no reviewer at all.

| Environment  | Protection                                                                    | Who                                                      |
| ------------ | ----------------------------------------------------------------------------- | -------------------------------------------------------- |
| `staging`    | none — deploys on every push to `main`                                        | automatic                                                |
| `production` | required reviewer `Merlin-Song` (teammate simulator) and branch policy `main` | `Merlin-Song` approves or rejects the pending deployment |

Read the protection back with:

```bash
gh api "repos/$REPO_SLUG/environments/production" --jq '.protection_rules'
gh api "repos/$REPO_SLUG/environments/production/deployment-branch-policies" \
  --jq '.branch_policies[].name'
```

## What to do when production is waiting

1. Find the run and the pending deployment:

   ```bash
   gh run list --repo "$REPO_SLUG" --workflow release.yml
   gh api "repos/$REPO_SLUG/actions/runs/<run-id>/pending_deployments" \
     --jq '.[] | {environment: .environment.name, id: .environment.id, wait_timer}'
   ```

2. Confirm the commit is the one you expect (`git log -1 --oneline`), then, as
   the required reviewer (`Merlin-Song`), approve or reject:

   ```bash
   # approve
   jq -n --argjson id <environment-id> \
     '{environment_ids: [$id], state: "approved", comment: "Approved for production"}' > /tmp/review.json
   GH_TOKEN="$(gh auth token --user Merlin-Song)" gh api --method POST \
     "repos/$REPO_SLUG/actions/runs/<run-id>/pending_deployments" \
     --input /tmp/review.json

   # reject (the "no accidental release" path)
   jq -n --argjson id <environment-id> \
     '{environment_ids: [$id], state: "rejected", comment: "Triggered by mistake"}' > /tmp/review.json
   GH_TOKEN="$(gh auth token --user Merlin-Song)" gh api --method POST \
     "repos/$REPO_SLUG/actions/runs/<run-id>/pending_deployments" \
     --input /tmp/review.json
   ```

   - **Approved**: the `deploy-production` job resumes and completes; the
     deployment history records a successful production deployment.
   - **Rejected**: the production job fails, the run concludes `failure`, and
     nothing reaches production; the staging deployment from the same run
     stands. The production deployment ends with status `failure` (the
     Deployments API has no separate "rejected" state) while the workflow run
     record and the review comment are the audit trail for the rejection.

3. Watch the run finish with `gh run view <run-id>` and confirm the deployment
   statuses:

   ```bash
   gh api "repos/$REPO_SLUG/deployments?environment=production&per_page=5" \
     --jq '.[] | {id, sha: .sha[0:7], created_at, statuses_url}'
   ```

## Publishing the GitHub Release

After a production deployment succeeded, publish the release with generated
notes from `main`:

```bash
gh release create v0.1.0 --generate-notes --title "v0.1.0" --repo "$REPO_SLUG"
```

The GitHub Release is the human-facing record; the deployment history and the
workflow run are the audit trail of what actually shipped.

## What we observed while applying it

- **Free plan.** Required reviewers and deployment branch policies on the
  `production` environment were accepted on this public repository on the Free
  plan.
- **Waiting.** Merging the release workflow deployed `staging` automatically
  (`in_progress` → `success`), then `deploy-production` sat in `waiting`. The
  production deployment already existed with status `waiting`.
  `GET repos/<owner>/<repo>/actions/runs/<run-id>/pending_deployments` listed
  it with its environment id, `Merlin-Song` as the reviewer, and
  `current_user_can_approve: false` for the maintainer account — only the
  required reviewer can approve or reject.
- **Approval.** Posting `state: "approved"` as `Merlin-Song` moved the
  deployment `waiting` → `queued` → `in_progress` → `success`; the job
  completed and the run concluded `success`.
- **Accidental run.** `gh workflow run release.yml --ref main` re-ran the
  whole pipeline: staging deployed again and production waited. Posting
  `state: "rejected"` as `Merlin-Song` ended the production deployment in
  `failure`, marked `deploy-production` failed, and the run concluded
  `failure`; the staging deployment from that run stayed successful.

## If a release goes wrong

Do not edit or re-run the production environment rules under pressure. Follow
the hotfix and rollback runbooks (`hotfix.md`, `rollback.md`, produced in
Lab 09): ship the smallest fix through the same gate, or roll back the
deployment and reconcile afterwards.

<!-- produced-by: Lab 08 — release-environments -->
