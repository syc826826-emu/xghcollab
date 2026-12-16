> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 08 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** `gh api repos/$REPO_SLUG/environments --jq '.environments[].name'` lists them. To see the protection: `gh api repos/$REPO_SLUG/environments/production --jq '.protection_rules'`.
2. **Level 2 — The specific bit you are stuck on.** A workflow that targets an environment with required reviewers will sit in `waiting` state. Look at the run: `gh run list --workflow release.yml`.
3. **Level 3 — The check that will tell you you are done.** The pending deployment shows up as a deployment with no `success` status until the reviewer approves: `gh api repos/$REPO_SLUG/deployments --jq '.[] | {environment,statuses_url}'`. Then run `bash curriculum/labs/08-release-environments/verify.sh`.
