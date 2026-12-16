> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 10 — InnerSource: reuse across teams

**Scenario.** `web-app` needs the tax table that already exists in
`platform-api`. Duplicating it is forbidden. You are not on that team. What
now?

**Estimated time:** 75 minutes
**Prerequisites:** Lab 00

## What you will practise

- Searching across the organization before building anything new.
- InnerSource courtesy: propose in an issue in the source repository first.
- A **cross-repository pull request** (`org:branch` as the head).
- Publishing shared code as a GitHub Package and consuming it from another
  repository — not copy-paste.
- Why enterprises keep everything in one organization.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 1. Search before you build

```bash
gh search code "taxRateBps" --owner "$ORG"
gh search repos "tax" --owner "$ORG"
```

Record the search you ran and what you found. In a real enterprise this is why
*Internal Repositories* — org-wide read access to every repository — exists.

### 2. Open an issue in the source repository

Propose the change in an issue in the **source** repository (`$REPO_API`), not
as a surprise PR. Link it to the consuming repository's issue. This is the
InnerSource courtesy norm: propose, then contribute.

### 3. Open a cross-repo pull request

Both repositories are in the same organization and you have push access to
both, so GitHub allows it:

```bash
# Clone the source repository first - it is a different repository from the
# one you are standing in. Then work on a branch of it.
git clone "https://github.com/${REPO_API}.git" ../platform-api
cd ../platform-api
git checkout -b feat/42-export-report
# ... create the shared module here, and commit it ...
git push origin feat/42-export-report

gh pr create --repo "${REPO_WEB_APP}" \
  --base main --head "${ORG}:feat/42-export-report" \
  --title "[Lab 10] Share the tax table across repositories"
```

> **Why a bare `${ORG}:feat/...` push does not work.** `git push
> "${ORG}:feat/42-export-report"` looks like a `remote:branch` pair, but git
> parses a repository argument containing a `:` as a **URL** — so it tries to
> resolve a host named after your organization and fails. Write the URL and
> the refspec separately, as above (or use the clone's `origin`).

> And do not skip the clone: without it you are still standing in the lab
> repository, and pushing its working copy would publish the entire
> `orders-api` tree into `platform-api`.

Get the `team-core` reviewer to approve.

### 4. Publish for real consumption

Rather than copy-paste, publish the shared code so the consumer installs it:

- **Option A — a GitHub Package (npm):** publish the shared module to GitHub
  Packages and consume it from `web-app` with a version range.
- Option B — a pnpm workspace across both repositories.
- Option C — a git submodule.

Prove the consumer installs and imports it, and that the build fails if the
dependency is wrong. Prefer **Option A**: it is what enterprises actually do,
and it is the version that keeps the shared code *shared*.

The verifier reads the package list and the consumer's `package.json`, and
needs the `read:packages` scope:

```bash
gh auth refresh -s write:packages,read:packages
```

### 5. Produce the artifact

Write `docs/api/shared-tax-table.md` — the reference for the shared module —
and note how a consumer is expected to propose changes back upstream. End it
with:

```html
<!-- produced-by: Lab 10 — innersource-reuse -->
```

### 6. Reflect

Which of the repository-level rules would break if `platform-api` were in a
different organization? (Cross-repo PRs, org-level rulesets, org Projects
aggregation, org Discussions.) That is exactly why enterprises keep everything
in one organization.

## Success criteria

- A pull request exists in `${REPO_WEB_APP}` whose head repository is
  `${REPO_API}` (or `${REPO_SHARED}`).
- The shared package was published and consumed.
- `docs/api/shared-tax-table.md` exists with a
  `<!-- produced-by: Lab 10 — innersource-reuse -->` footer.

Check your work:

```bash
bash curriculum/labs/10-innersource-reuse/verify.sh
```

## What this solves

*Visibility + reuse.* Code stops being invisible across team boundaries, and
the cost of contributing upward becomes the same as contributing to your own
team.

## Enterprise reality

GHE adds Internal Repositories (org-wide read, write only for the owning team)
and advanced visibility policies. The cross-repo PR and the shared-package
publish are both real on the Free plan.

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
