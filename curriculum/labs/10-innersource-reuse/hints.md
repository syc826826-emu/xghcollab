> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 10 — hints

Three levels of nudge. Read one, try again, then read the next.

1. **Level 1 — Where to start.** `gh search code taxRateBps --owner $ORG` searches across every repository in the organization. It needs `read:org`, which your token has.
2. **Level 2 — The specific bit you are stuck on.** A cross-repo PR needs the head specified as `owner:branch`: `--head ${ORG}:feat/42-export-report`. Push the branch to the source repo first — from the `platform-api` clone, `git push origin feat/42-export-report` (a bare `git push "${ORG}:feat/42-export-report"` is parsed as a URL and fails).
3. **Level 3 — The check that will tell you you are done.** To publish to GitHub Packages: add `.npmrc` with `//npm.pkg.github.com/:_authToken=${NODE_AUTH_TOKEN}`, set `publishConfig.registry` to `https://npm.pkg.github.com`, and refresh your token with `gh auth refresh -s write:packages,read:packages`. Then run `bash curriculum/labs/10-innersource-reuse/verify.sh`.
