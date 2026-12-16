> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 09 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** Cut the release from the hotfix branch without merging — cut it **before** you merge the hotfix. Head-branch auto-delete is GitHub's default for new repositories, so once the pull request merges, `hotfix/42-tax-rounding` is gone and there is nothing left to tag. `git switch hotfix/42-tax-rounding && gh release create v0.1.1 --target hotfix/42-tax-rounding --generate-notes --repo "$REPO_SLUG"`.
2. **Level 2 — The specific bit you are stuck on.** To reconcile, open a PR from `main` into your sprint branch: `gh pr create --repo "$REPO_SLUG" --base <sprint-branch> --head main`.
3. **Level 3 — The check that will tell you you are done.** The bypass is set on the `main` ruleset, not on the hotfix branch. Get the ruleset id with `gh api repos/$REPO_SLUG/rulesets --jq '.[] | select(.name == "main-protection") | .id'`. Then run `bash curriculum/labs/09-hotfix-path/verify.sh`.
