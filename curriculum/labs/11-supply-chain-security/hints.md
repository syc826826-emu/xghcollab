> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 11 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** Secret scanning push protection is already enabled on this repository — `gh api repos/$REPO_SLUG --jq .security_and_analysis`. You do not have to turn anything on for the push to be blocked.
2. **Level 2 — The specific bit you are stuck on.** CodeQL findings appear under **Security → Code scanning** on the repository, and in the PR's Checks tab once the analysis completes.
3. **Level 3 — The check that will tell you you are done.** Semgrep's rule id must be unique and the file must be under a directory semgrep scans. `semgrep --config .semgrep/ src/` runs only your rules. Then run `bash curriculum/labs/11-supply-chain-security/verify.sh`.
