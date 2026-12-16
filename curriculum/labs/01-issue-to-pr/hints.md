> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 01 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** Start with `gh issue list --repo "$REPO_SLUG" --label enhancement`. The template fields are the acceptance criteria — write them before you write code.
2. **Level 2 — The specific bit you are stuck on.** The PR must be titled `[Lab 01] Export order report as CSV` or the `pr-title` check fails and you will not be able to merge. Use `gh pr create --repo "$REPO_SLUG" --title "[Lab 01] Export order report as CSV" --body-file pr-body.md`.
3. **Level 3 — The check that will tell you you are done.** `gh issue view <n> --repo "$REPO_SLUG" --json state,closedByPullRequestsReferences` shows you exactly which PR closed the issue. Then run `bash curriculum/labs/01-issue-to-pr/verify.sh`.
