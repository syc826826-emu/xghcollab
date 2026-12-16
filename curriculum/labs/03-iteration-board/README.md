> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 03 — The iteration board

**Scenario.** Sprint planning. The lead wants one board spanning the team's
work, visible without asking anyone.

**Estimated time:** 60 minutes
**Prerequisites:** Lab 01, Lab 02

## What you will practise

- Creating a Projects v2 board under the organization (not a personal account).
- Custom fields: a single select, an iteration field and a number estimate.
- Views that answer a question rather than show everything.
- The board's built-in automation workflows — watching a card move itself.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 1. Refresh the token scope

`gh project` needs the `project` scope:

```bash
gh auth refresh -s project
gh project list --owner "$ORG"
```

If `gh project list` still fails with `missing required scopes [read:project]`,
the refresh did not take effect.

### 2. Create the board under the organization

An org-owned board is the org-level-Projects story this lab tells — and it is
the one `reset.sh` can delete.

```bash
gh project create --owner "$ORG" --title "Northwind — Sprint 1"
```

### 3. Add items to the board

Add the Lab 01 and Lab 02 issues and PRs — first by hand in the web UI, then
via the CLI. The item is identified by its **URL**; the positional argument is
the _project_ number:

```bash
gh project item-add <project-number> --owner "$ORG" \
  --url "https://github.com/${REPO_SLUG}/issues/<n>"
```

### 4. Add the fields

- **Status** — single select: `Todo`, `In Progress`, `In Review`, `Done`.
  Projects v2 already has a built-in **Status** field, so do not create a
  second one — either **edit the built-in field in the web UI** and add the
  `In Review` option, or create a distinctly-named field instead:

  ```bash
  gh project field-create <project-number> --owner "$ORG" \
    --name Stage --data-type SINGLE_SELECT \
    --single-select-options "Todo,In Progress,In Review,Done"
  ```

- **Iteration** — an iteration field with dates for two sprints. **The CLI
  cannot create this field**: `field-create --data-type` accepts only `TEXT`,
  `SINGLE_SELECT`, `DATE` and `NUMBER`. Add it from the project's **Add field**
  menu in the web UI.
- **Estimate** — a number field:

  ```bash
  gh project field-create <project-number> --owner "$ORG" \
    --name Estimate --data-type NUMBER
  ```

### 5. Move items between iterations

Create two iterations and move items between them; set the second iteration's
dates to a sprint.

### 6. Build a view

Configure a view filtered to **Iteration = Sprint 1 AND Status ≠ Done**, sorted
by `Estimate`. Views are configured in the web UI, not the CLI.

### 7. Automate the status transition

A board you update by hand is a spreadsheet with extra steps. Open the
project's **Workflows** menu (⋯ → **Workflows**). GitHub switched two workflows
on when the board was created, and they are already running:

| Workflow                | Trigger                                           | What it does            |
| ----------------------- | ------------------------------------------------- | ----------------------- |
| **Item closed**         | an issue or pull request in the project is closed | sets `Status` to `Done` |
| **Pull request merged** | a pull request in the project is merged           | sets `Status` to `Done` |

The workflows move the **built-in `Status` field**. If you took the `Stage`
route in task 4, the built-in `Status` is still on the card — watch that one
move.

**Make one fire.** Open a throwaway issue — _"Automation demo"_ — add it to the
board, and then close it. Do **not** drag the card: watch `Status` change to
`Done` by itself. That is the automation doing your job, and it is the thing a
board is for.

**Then look at where a team would change it.** Open **Workflows → Item closed →
Edit** and see what the workflow lets you configure — the `Status` value it
sets. If it offers a different option, point it at `In Review` and save it; the
next item you close lands in `In Review` instead of `Done`. That single setting
is where a team encodes what "finished" means to them.

The merge-triggered workflow behaves the same way: put a pull request on the
board _before_ you merge it, and the card moves on the merge. The third route —
a workflow you write that calls the Projects GraphQL API — is Lab 06's
material. `gh project` has no REST endpoint, so anything you write there will
be GraphQL.

### 8. Save the board URL

Note that it is per-project, not per-repository.

## Success criteria

- The project exists under the organization.
- It has a single-select field carrying the four options (`Status`, edited in
  the web UI, or the `Stage` field you created), an `Iteration` field, and an
  `Estimate` field.
- At least one item is on the board.
- At least one card carries `Status` = `Done`, put there by the workflow rather
  than by your hand.

Check your work:

```bash
bash curriculum/labs/03-iteration-board/verify.sh
```

## What this solves

_Visibility._ "Who is doing what, by when" without asking in standup — and the
board is _derived_ from issues and PRs, so it cannot drift out of sync the way
a spreadsheet does.

## Enterprise reality

GHE adds **organization-level** Projects that aggregate across every repository
in the organization — the actual answer to "our four teams each have their own
board".

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
