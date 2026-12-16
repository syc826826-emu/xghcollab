> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 07 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** CODEOWNERS must be in `.github/CODEOWNERS`, `docs/CODEOWNERS` or the root `CODEOWNERS`. Only `.github/CODEOWNERS` is versioned alongside everything else.
2. **Level 2 — The specific bit you are stuck on.** A team handle must name your organization: `@your-org/team-core`. A file committed to git cannot read a shell variable, so type your organization's login literally — `source curriculum/scripts/env.sh` and then `echo $ORG_LOGIN` gives it to you. To read existing review requests: `gh api repos/$REPO_SLUG/pulls/<n>/requested_reviewers --jq '.users[].login, .teams[].slug'`.
3. **Level 3 — The check that will tell you you are done.** To prove which pattern wins, open a PR that touches both `/src/domain/` and `/docs/runbooks/` and look at the **Reviewers** box on the PR — GitHub shows the resolved owner. Then run `bash curriculum/labs/07-ownership-codeowners/verify.sh`.
