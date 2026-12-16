> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 06 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** The merge box on the PR page lists every check the base branch is waiting for. Copy the job names from there — they are the exact contexts the ruleset needs.
2. **Level 2 — The specific bit you are stuck on.** `act -l` lists the jobs in the workflow. `act -j verify` runs one. On Windows, `act` needs `-P ubuntu-latest=nektos/act-environments-ubuntu:24.04`.
3. **Level 3 — The check that will tell you you are done.** If a PR becomes unmergeable with _"Expected — Waiting for status to be reported"_, a required check is not being reported under the name the ruleset expects. Compare the ruleset's `required_status_checks[].context` with the job names. Then run `bash curriculum/labs/06-ci-gate/verify.sh`.
