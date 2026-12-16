> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 04 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** `gh api --method POST repos/$REPO_SLUG/pulls/<n>/comments` needs `commit_id`, `path`, `line` and `side`. Get the commit id from `gh pr view <n> --repo "$REPO_SLUG" --json headRefOid --jq .headRefOid`.
2. **Level 2 — The specific bit you are stuck on.** `gh auth switch --user $TEACHME` changes the active account for every later `gh` call; `gh auth switch --user "$GITHUB_USER"` switches back. For one command only: `GH_TOKEN="$(gh auth token --user $TEACHME)" gh pr review <n> --repo "$REPO_SLUG" --approve`.
3. **Level 3 — The check that will tell you you are done.** If `gh pr review --approve` reports that you cannot approve your own pull request, that is the answer to task 6 — you are still signed in as the author. Switch accounts. Then run `bash curriculum/labs/04-code-review/verify.sh`.
