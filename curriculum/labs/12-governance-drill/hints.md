> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 12 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** For path filtering, ask the API for the files each PR touched: `gh api repos/$REPO_SLUG/pulls/<n>/files --jq '.[].filename'` and filter for `src/domain/`.
2. **Level 2 — The specific bit you are stuck on.** A bypass is visible as a merge performed with `--admin`. The API's `merged_by` field plus the absence of an approving review is the signal.
3. **Level 3 — The check that will tell you you are done.** `gh api orgs/$ORG/memberships/$TEACHME --method DELETE` removes the org membership. Team membership is a separate endpoint. Then run `bash curriculum/labs/12-governance-drill/verify.sh`.
