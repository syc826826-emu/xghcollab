> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 01 — Issue → branch → pull request

**Scenario.** The product manager files issue *"Export order report as CSV"*.
Pick it up.

**Estimated time:** 60 minutes
**Prerequisites:** Lab 00

## What you will practise

- Opening an issue from the repository's issue form and seeing what the
  template forces you to supply.
- The one trail from requirement to code to closure: issue → branch → commit →
  pull request → merge.
- Conventional Commits and the `[Lab 01]` PR-title convention.
- Extending the `orders-api` export without fixing the flaws the kit planted.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 1. Open an issue from the template

`gh issue create --template feature_request.yml` is not a thing — either use the
web UI's **New issue** chooser, or create the issue from the command line with
a body that matches the template's fields:

```bash
gh issue create --repo "$REPO_SLUG" \
  --title "[Feature]: Export order report as CSV" \
  --label enhancement --label lab:01 \
  --body "$(cat <<'EOF'
### What problem does this solve?
Customers need their order history as a CSV export.

### Proposed behaviour
Export orders as CSV, optionally filtered by a placed-at date range.

### Acceptance criteria
- The response is CSV with a header row
- Filtering by date range includes only orders in that range
EOF
)"
```

Every `gh` write names its target with `--repo "$REPO_SLUG"` — never rely on
an inferred default. Then compare: what does the template force you to supply
that a blank issue would not?

### 2. Triage the issue

Label it `enhancement` and `lab:01` (if the create command above did not already
add them), assign it to yourself, and add a comment with your implementation
plan:

```bash
gh issue edit <n> --repo "$REPO_SLUG" --add-label enhancement --add-label lab:01
gh issue edit <n> --repo "$REPO_SLUG" --add-assignee "$GITHUB_USER"
gh issue comment <n> --repo "$REPO_SLUG" --body "Plan: add exportOrderCsv to src/application/exportReport.ts, filter by placedAt, add tests."
```

`enhancement` ships as a default GitHub label; `feature` (the name the design
spec originally used) does not, so it would have to be created first.

### 3. Create the branch

Use the issue number in the branch name:

```bash
git switch -c feat/42-export-report
```

### 4. Implement the export

- Extend `src/application/exportReport.ts` with
  `exportOrderCsv(orders: Order[], filter?: { placedFrom?: string; placedTo?: string }): string`
  that filters orders by `placedAt` and emits the same CSV shape as `toCsv`.
- **Add the following, deliberately**: an `any` in the public signature, and
  leave the existing `toCsv` cell quoting as it is.
- Add tests for the filtering and for the row shape. Do **not** write a test
  for cell quoting — you have not implemented it yet, and Lab 11 is where that
  gap becomes visible.

### 5. Commit

Commit with a Conventional Commit message. It will be enforced twice before you
are done: by `commitlint` in CI from Lab 06, and by the platform itself from
Lab 05 via a commit-message ruleset. Anticipate it.

```bash
git add src/application/exportReport.ts src/application/exportReport.test.ts
git commit -m "feat: export orders as CSV with a date-range filter"
```

### 6. Push and open the pull request

Push the branch and open the PR from the template. The title must be
`[Lab 01] Export order report as CSV` — the `pr-title` workflow enforces that
format.

```bash
git push -u origin feat/42-export-report
```

Write the PR body in a file (the template is below, in
`.github/PULL_REQUEST_TEMPLATE.md`) and include `Fixes #<n>` in the **Linked
issue** section. Add the export's API reference as `docs/api/orders-export.md`
with the footer `<!-- produced-by: Lab 01 — issue-to-pr -->`; it rides along
in the PR and lands on `main` when the PR merges.

```bash
gh pr create --repo "$REPO_SLUG" --base main --head feat/42-export-report \
  --title "[Lab 01] Export order report as CSV" --body-file pr-body.md
```

### 7. Merge it

Watch the `verify` and `pr-title` checks go green, then merge:

```bash
gh pr merge --repo "$REPO_SLUG" --merge
```

## Success criteria

- An issue exists labelled `lab:01` and `enhancement`.
- A merged PR titled `[Lab 01] ...` closed the issue via `Fixes`.
- `src/application/exportReport.ts` on `main` exports `exportOrderCsv`.
- `docs/api/orders-export.md` is on `main` with a
  `<!-- produced-by: Lab 01 — issue-to-pr -->` footer.

Check your work:

```bash
bash curriculum/labs/01-issue-to-pr/verify.sh
```

## What this solves

*Visibility.* One canonical entry point per unit of work; the link from
requirement → code → closure is machine-followable, which is what makes Lab 12's
audit possible.

## Enterprise reality

On GHE, the PR body auto-fills from the template, branch names are validated
against a naming convention, and required issue links can be *enforced* rather
than conventional.

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
