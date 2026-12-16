> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 00 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** Everything you need is in `curriculum/setup.md`. Do section 0 first — §0.0 resolves the names your environment uses (your organization and your teammate are both derived from your own account), and the transport fix in §0.1 stops a confusing failure later.
2. **Level 2 — The specific bit you are stuck on.** The transfer command is `gh api --method POST repos/$GITHUB_USER/xghcollab/transfer -f new_owner=$ORG_LOGIN`, and afterwards your local `origin` still points at the old URL until you run `git remote set-url origin "https://github.com/${REPO_SLUG}.git"`.
3. **Level 3 — The check that will tell you you are done.** Run `bash curriculum/labs/00-setup/verify.sh`. Any line that says FAIL names exactly what is missing.
