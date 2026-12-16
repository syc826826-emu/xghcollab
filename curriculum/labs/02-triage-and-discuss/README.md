> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 02 — Triage and discuss

**Scenario.** Support escalated five issues overnight. One of them is a design
question nobody has agreed on yet. The PM wants a "what are we doing about X"
thread that is not a task.

**Estimated time:** 60 minutes
**Prerequisites:** Lab 01

## What you will practise

- Telling an open-ended design question (a Discussion) from a trackable task
  (an Issue) — and using each for what it is good at.
- A label taxonomy for triage: severity, reproducibility, duplication.
- Milestones as a release rollup.
- Turning a Discussion's outcome into a decision record that outlives the chat.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 0. Seed the support queue

Nothing has filed these five issues yet, so the lab starts by creating them.
First create the labels the taxonomy needs and the one extra label that marks
the seeded five — every `gh` write names its target:

```bash
gh label create "support:" --repo "$REPO_SLUG" --description "Support issues seeded for Lab 02" --color "B60205" 2>/dev/null || true
for lbl in "needs-repro:Needs a minimal reproduction" "P1:Blocks a release" "P2:Degrades the release" "P3:Cosmetic" "good-first-issue:Suitable for a first contribution"; do
  name="${lbl%%:*}"; desc="${lbl#*:}"
  gh label create "$name" --repo "$REPO_SLUG" --description "$desc" 2>/dev/null || true
done
```

`bug`, `duplicate` and `enhancement` ship by default; `needs-repro`, `P1`,
`P2`, `P3` and `good-first-issue` have to be created.

Then create the five issues from the bug-report form
(`.github/ISSUE_TEMPLATE/bug_report.yml`), each labelled `support:`, one for
each of these five situations:

| #   | The issue                                                                                      | Its shape                |
| --- | ---------------------------------------------------------------------------------------------- | ------------------------ |
| 1   | Export report returns an empty CSV for orders placed today                                     | the **canonical** report |
| 2   | Export report returns an empty CSV for orders placed today (a second report of the same thing) | a **duplicate** of #1    |
| 3   | The export screen shows a spinner forever, with no log line                                    | needs a **repro**        |
| 4   | Checkout returns HTTP 500 for every customer since 09:00                                       | **P1**                   |
| 5   | The export screen uses a slightly different font from the rest of the app                      | **P3**                   |

For example:

```bash
gh issue create --repo "$REPO_SLUG" \
  --title "Export report returns an empty CSV for orders placed today" \
  --body "Component: exportReport\nSteps to reproduce: ...\nExpected: ...\nActual: ..." \
  --label "support:"
```

Repeat for the other four. The `support:` label is what the verifier counts —
it tells it which five issues to count, so the count stays meaningful after the
lab adds issues of its own.

### 1. Discussion first

Discussions were already enabled in Lab 00 (`curriculum/setup.md` §5) — confirm
it, and enable it if it says `false`:

```bash
gh api "repos/$REPO_SLUG" --jq .has_discussions
gh api --method PATCH "repos/$REPO_SLUG" -F has_discussions=true
```

Create the _RFC_ category if the default set does not have one (**Settings →
Discussions → Categories**), then open a Discussion in it:

> Polling vs SSE for export status?

Post a reply. Note what you **cannot** do: assign it, give it a due date, or
close it.

### 2. Contrast with an issue

Open a second item as an issue and list the structural differences: assignee,
milestone, state reason, `Fixes #` linking, automatic closure on merge.

### 3. Triage the five support issues

Work through the five seeded issues:

```bash
gh issue list --repo "$REPO_SLUG" --label "support:"
```

Apply a taxonomy — `bug`, `P1`/`P2`/`P3`, `needs-repro`, `duplicate`,
`good-first-issue`. For example:

```bash
gh issue edit <n> --repo "$REPO_SLUG" --add-label "P1"
```

Note which of these GitHub ships by default and which you had to create. Then
find the duplicate (issues #1 and #2) and close it by label plus a comment
referencing the canonical issue:

```bash
gh issue edit <dup> --repo "$REPO_SLUG" --add-label duplicate
gh issue comment <dup> --repo "$REPO_SLUG" --body "Duplicate of #<canonical>."
gh issue close <dup> --repo "$REPO_SLUG" --reason "not planned"
```

### 4. Milestone

Create milestone `v1.4` with a due date, attach the issues that belong to this
release, read the milestone's closed/total rollup, and note what happens to
items past the due date:

```bash
gh api --method POST "repos/$REPO_SLUG/milestones" -f title=v1.4 -f due_on=2026-12-31T00:00:00Z
gh api --method PATCH "repos/$REPO_SLUG/issues/<n>" -F milestone=<milestone-number>
```

### 5. Produce the artifact — the ADR

Write `docs/adr/ADR-0001-export-status-transport.md` recording the Discussion's
outcome: context, decision, consequences, alternatives considered. Follow the
template in `docs/adr/README.md`, and add the new ADR to the index table in that
file. End the ADR with:

```html
<!-- produced-by: Lab 02 — triage-and-discuss -->
```

Then commit it and push it to `main` — the verifier reads it from GitHub, not
from your working tree:

```bash
git add docs/adr/ADR-0001-export-status-transport.md docs/adr/README.md
git commit -m "docs: record the export status transport decision"
git push origin main
```

## Success criteria

- Discussions are enabled; an RFC discussion exists with at least one reply.
- The five `support:`-labelled issues carry taxonomy labels.
- Milestone `v1.4` exists with a due date and at least one attached issue.
- `docs/adr/ADR-0001-export-status-transport.md` is on `main` with the correct
  footer and the four sections the template asks for (`Context`, `Decision`,
  `Consequences`, `Alternatives considered`).

Check your work:

```bash
bash curriculum/labs/02-triage-and-discuss/verify.sh
```

## What this solves

_Visibility + Traceability._ Open-ended questions do not belong in the task
list, and decisions must outlive the chat window.

## Enterprise reality

GHE adds org-level Discussions — one forum across every repository, which is
the "decision archive" pattern — plus per-repo categories.

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
