> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 00 — Provision the environment

**Scenario.** You joined Northwind Trading this morning. IT gave you a GitHub
account. The platform team handed you a repository and a wiki page nobody has
updated since 2024. Get access to exactly the right things — no more, no less.

**Estimated time:** 45 minutes
**Prerequisites:** none

## What you will practise

- Creating an organization, its teams and its repositories — and understanding
  why the organization exists at all.
- Transferring a repository into an organization, and what that unlocks.
- Least-privilege permissions: what `Triage`, `Push` and admin each allow.
- Writing the onboarding guide you wish you had been handed.

## Tasks

Open a terminal in the repository root and source the environment file first —
it resolves your GitHub identity (`$GITHUB_USER`) and derives `$ORG_LOGIN` and
`$TEACHME` from it:

```bash
source curriculum/scripts/env.sh
```

### 1. Follow the setup runbook

Follow `curriculum/setup.md` sections 0–9. It is the runbook; this lab is the
checkpoint at the end of it. In outline:

- create the organization `$ORG_LOGIN` (derived from your own account) on the
  Free plan, and the three teams `team-core`, `team-platform`, `team-web`;
- create the three sibling repositories `platform-api`, `shared-lib`, `web-app`;
- invite the teammate account (`$TEACHME`) to the organization and to
  `team-core`;
- transfer `xghcollab` into the organization and point your local `origin` at
  the new URL (`git remote set-url`).

Read the runbook end to end before running anything: several steps create
outward-facing things and one of them moves this repository.

### 2. Least-privilege drill

`curriculum/setup.md` §4.1 _is_ the drill. It grants the teammate `Triage` on
`web-app` (they inherit `push` on the lab repository from `team-core`) and then
has you attempt four actions **as the teammate**:

| #   | Attempt                             | Command                                                                                |
| --- | ----------------------------------- | -------------------------------------------------------------------------------------- |
| a   | push a branch to the lab repository | `git push origin lab/00-drill`                                                         |
| b   | merge a pull request                | `gh pr merge <n> --repo "$REPO_SLUG" --admin`                                          |
| c   | change repository settings          | `gh api --method PATCH "repos/${REPO_SLUG}" -F has_issues=false`                       |
| d   | create a branch in `web-app`        | `gh api --method POST "repos/${REPO_WEB_APP}/git/refs" -f ref=refs/heads/lab/00-drill` |

Run them as the teammate without switching accounts:

```bash
export GH_TOKEN="$(gh auth token --user "$TEACHME")"
```

Record what actually happened for each attempt.

### 3. Write `docs/onboarding/01-first-week.md`

Write the guide you would hand the next joiner. It must cover:

- how to get access, and what a team is;
- which repositories exist and who owns each;
- how to get a change reviewed;
- one paragraph recording what each permission level could and could not do
  in the least-privilege drill, and what surprised you.

End the file with the provenance footer:

```html
<!-- produced-by: Lab 00 — setup -->
```

Then commit it and push it to `main` — the verifier reads it from GitHub, not
from your working tree.

```bash
git add docs/onboarding/01-first-week.md
git commit -m "docs: add the first-week onboarding guide"
git push origin main
```

## Success criteria

- `gh api "orgs/$ORG_LOGIN"` succeeds; the three teams exist; the teammate is
  an org member and a member of `team-core`; the three sibling repositories
  exist; the lab repository is owned by the organization; `gh auth status`
  lists two accounts.
- `.github/ISSUE_TEMPLATE/config.yml` names your organization and contains no
  `{{ORG_LOGIN}}` placeholder.
- `docs/onboarding/01-first-week.md` is on `main` (the verifier reads it through
  the contents API), ends with the correct footer, and mentions the word
  "team" at least three times.

Check your work:

```bash
bash curriculum/labs/00-setup/verify.sh
```

## What this solves

_Visibility_ and _Enforceability_ begin with permission boundaries. Access is
granted deliberately, per team, and is auditable — not scattered across twelve
direct invitations.

## Enterprise reality

On GitHub Enterprise with Enterprise Managed Users this whole step is
IdP-driven. Provisioning, group mapping and deprovisioning happen through your
identity provider, and nobody has to remember to remove anyone. The manual
`gh api` calls in `setup.md` are the stand-in for that.

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
Everything this lab creates on GitHub (the organization, teams and sibling
repositories) is outside git history; `curriculum/scripts/reset.sh` handles the
lab-owned repository state.
