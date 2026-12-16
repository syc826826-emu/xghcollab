> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 02 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** `gh api --method PATCH repos/$REPO_SLUG -F has_discussions=true` — then refresh the Issues tab; the Discussions tab appears next to Issues.
2. **Level 2 — The specific bit you are stuck on.** A milestone is created with `gh api --method POST repos/$REPO_SLUG/milestones -f title=v1.4 -f due_on=2026-12-31`. Attach with `-f issue_numbers[]=1`. `gh issue edit <n> --repo "$REPO_SLUG" --add-label 'P1'` adds a label.
3. **Level 3 — The check that will tell you you are done.** `gh issue list --repo "$REPO_SLUG" --label 'needs-repro' --state open` finds the triage queue. Then run `bash curriculum/labs/02-triage-and-discuss/verify.sh`.
