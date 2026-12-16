> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 05 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** `gh api --method POST repos/$REPO_SLUG/rulesets --input <file>` — the body is the file contents verbatim, no wrapper. Use `--jq '.id'` to find what you created and `gh api --method DELETE repos/$REPO_SLUG/rulesets/<id>` to remove it.
2. **Level 2 — The specific bit you are stuck on.** If `git push origin main` is _not_ rejected, the ruleset did not apply. Check `gh api repos/$REPO_SLUG/rulesets --jq '.[] | {name,enforcement,conditions}'` — `enforcement` must be `active` and the condition must include `~DEFAULT_BRANCH`. Remember that changing a ruleset is a read-modify-write: `PUT repos/$REPO_SLUG/rulesets/<id>` replaces the _whole_ body, so fetch it first, edit it, then send it back with `--input current.json`. Sending only the part you changed silently drops the rules you did not mention.
3. **Level 3 — The check that will tell you you are done.** The bypass list lives in the ruleset body: `"bypass_actors": [{"actor_id": <user id>, "actor_type": "User", "bypass_mode": "pull_request"}]`. Get the user's id from `gh api users/$TEACHME --jq .id`. Use `User`, not `Team`: a team bypass grants the whole team direct push, which would defeat the "push to main → rejected" wall. Use `bypass_mode: pull_request` so the bypass is a recorded merge rather than a direct push. Then run `bash curriculum/labs/05-branch-rules/verify.sh`.
