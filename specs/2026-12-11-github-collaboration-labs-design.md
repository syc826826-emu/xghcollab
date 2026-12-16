> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Design: `xghcollab` — GitHub Enterprise Collaboration Lab Curriculum

- **Status:** Draft for user review
- **Date:** 2026-12-11
- **Author:** Claude (Claude Code) with the repo owner
- **Location note:** this spec lives under `curriculum/` rather than `docs/` on purpose. Per the
  documentation separation convention defined in §12, `docs/` holds artifacts *the project work
  produced*, and `curriculum/` holds artifacts *the training produced*. This spec is a training
  artifact.

---

## 0. Amendment — 2026-12-14: portability

This spec was written on 2026-12-11 against one author's account and one machine. It has since been
amended so the curriculum can be **forked**: the kit is published publicly, and every fork runs on a
different machine, under a different GitHub account, in a different folder.

The change is not cosmetic. **GitHub organization logins and usernames share a single global
namespace.** The original design fixed them to `xghcollab-emu` (the emulated organization) and
`nwind-alex` (the teammate simulator), which would have made the curriculum usable by exactly one
person on earth — every later learner would fail at Lab 00 with a name-taken error, and their
environment would not match the documentation.

**What changed.** D2 and D3 now derive every name from the learner's own GitHub account, resolved at
run time by `curriculum/scripts/env.sh`:

| Name | Was | Now |
|---|---|---|
| the learner's account | a literal (`your-handle`) | `$GITHUB_USER`, detected from the active `gh` session |
| the emulated organization | `xghcollab-emu` | `$ORG_LOGIN` = `${GITHUB_USER}-emu` |
| the teammate simulator | `nwind-alex` | `$TEACHME` = `${GITHUB_USER}-mate` |
| the rehearsal organization | `xghcollab-rehearsal` | `$REHEARSAL_ORG` = `${GITHUB_USER}-rehearsal` |

The repository name (`xghcollab`) and the team slugs (`team-core`, `team-platform`, `team-web`) are
unchanged — they are scoped to the organization, so they cannot collide across forks.

**What did not change.** Every design decision below still stands: the two-account model, the Free
organization, the repository transfer, the twelve labs, and the mapping of GitHub Enterprise
capabilities to labs. Only the *names* became derived rather than fixed, and the plan's local-path
assumptions were replaced with runtime discovery.

The operational contract is `curriculum/PORTABILITY.md`; the implementation is
`curriculum/plans/2026-12-11-github-collaboration-labs-plan.md`.

---

## 1. Summary

Build a 12-lab, ~10-hour hands-on curriculum inside this repository that teaches enterprise-style
GitHub collaboration by *doing* it, not by reading about it.

The learner is cast as a senior engineer at a fictional company (**Northwind Trading**) working on a
small service (**`orders-api`**). Each lab is a realistic work episode that ends in a **real merged
pull request**, so the repository's own git history becomes the record of the learning.

The curriculum is derived from a shared AI discussion about how enterprises use GitHub
collaboration features together — Issues, Discussions, Projects, Pull Requests, Code Review,
Branch Protection / Rulesets, Actions, Environments, CODEOWNERS, Milestones, Cross-team
reproduction (InnerSource) — and covers the three pain points that discussion identified:
**visibility**, **enforceability**, and **traceability**.

---

## 2. Goals and non-goals

### Goals

1. Every collaboration concept is learned by **performing** it against real GitHub state, not by
   reading prose. `verify.sh` asserts the GitHub-side state actually changed.
2. Every lab ends with a merged PR in the lab repository, producing a coherent, realistic git
   history by Lab 12.
3. The learner experiences **both sides** of collaboration: author *and* reviewer, developer *and*
   platform administrator.
4. Every lab states explicitly **what this is solving** (mapped to the source discussion) and
   **what changes on real GitHub Enterprise** (the fidelity gap).
5. The environment is genuinely free-to-run and reproducible on Windows + Git Bash.

### Non-goals

- Not a GitHub feature encyclopedia. `curriculum/feature-glossary.md` covers breadth; labs cover
  depth on the features that matter for collaboration.
- Not a tutorial for any specific external service. The labs touch only GitHub (plus optional
  local tooling).
- Not a production-grade service. `orders-api` exists to be a plausible PR subject.
- Not a replacement for `docs.github.com`. Where the curriculum points at authoritative docs, it
  links rather than restates.

---

## 3. Decisions

| # | Decision | Rationale |
|---|---|---|
| D1 | **Two accounts**: the learner's personal account + one purpose-built teammate ("teammate simulator") account | GitHub forbids approving your own PR. Without a second identity, the code-review gate, "request changes", team-based CODEOWNERS enforcement, and multi-actor audit trail cannot be demonstrated truthfully. The learner explicitly asked to be taught how to provision it. |
| D2 | **Free GitHub Organization** holding the lab repo + 3 sibling repos, its login derived from the learner's account (`${GITHUB_USER}-emu`) | An org needs no second account and no payment. It unlocks **teams**, **team permissions**, **org-wide rulesets**, **org-level Projects**, **org-level Discussions**, and **cross-repo PRs** — none of which exist in a personal-account repo. The login is derived rather than fixed because organization logins are a global namespace (see §0). |
| D3 | **Transfer the lab repo into the org** (`$GITHUB_USER/xghcollab` → `$ORG_LOGIN/xghcollab`) | Unlocks three capabilities that are **impossible** in a personal-account repo on the Free plan: branch push restrictions, ruleset **bypass lists**, and team-based CODEOWNERS (`@$ORG_LOGIN/team-core`). It also makes teammate membership a *team* membership rather than a personal invite. GitHub permanently redirects the old URL; `git remote set-url` updates the clone. Reversible by transferring back. |
| D4 | **Substrate: TypeScript / Node 24 + pnpm** | Fastest local and CI feedback loop (≈3s local, ≈40s CI), and the richest **free-tier** toolchain: ESLint, Prettier, Vitest, CodeQL (JS/TS), Semgrep, osv-scanner, Dependabot. The npm supply-chain surface is ideal material for the security lab. |
| D5 | **Curriculum delivered in-repo** under `curriculum/` | Keeps lesson and exercise-subject in one place; the repo teaches what it contains. |
| D6 | **12 labs, ~60 minutes each (≈10h)** | Matches the depth option the learner selected. Numbered 01–12, with `00-setup` as a prerequisite onboarding unit. |
| D7 | **Documentation separation**: `docs/` = product artifacts, `curriculum/` = training artifacts | The learner asked how to keep work-produced documentation distinct from curriculum documentation. Answered with a producer-based namespace split plus mechanical markers (§12). |
| D8 | **"Living repo, gated labs"** curriculum structure | Every lab mutates the repo and ends in a merged PR. Chosen over per-lab seed branches (branch noise; loses the coherent history) and over a script-only "talk-and-script" curriculum (no real CI/review/deploy substrate). Mitigation: each lab records its starting SHA so any lab can be reset. |

---

## 4. Environment topology

```
        GitHub account 1                    GitHub account 2
        $GITHUB_USER  (learner)            $TEACHME  (teammate simulator)
        personal · admin                    personal · member
                 │                                   │
                 └──────────┬────────────────────────┘
                            ▼
                 ┌──────────────────────┐
                 │  ORG: $ORG_LOGIN      │   Free org · teams · org rulesets
                 │                      │
                 │  team-core           │  members: $GITHUB_USER, $TEACHME
                 │  team-platform       │  members: $GITHUB_USER
                 │  team-web            │  members: $TEACHME
                 │                      │
                 │  xghcollab     ◄─────┼── the lab repo (transferred in)
                 │  platform-api        │   Lab 10 source-of-truth for shared code
                 │  shared-lib          │   Lab 10 consumer
                 │  web-app             │   Lab 10 consumer
                 └──────────────────────┘
```

Every name above is **derived from your own GitHub account** at run time
(`curriculum/scripts/env.sh`), so a fork of this curriculum provisions its own organization instead
of colliding with anyone else's. See §0.

Team membership is deliberately **asymmetric** so Lab 00's least-privilege drill and Lab 12's
offboarding drill have something real to operate on.

**Why the org, specifically.** Three capabilities in this curriculum are *only* available because
the lab repo belongs to an organization rather than to a personal account:

1. **Branch push restrictions** — "restrict who can push to matching branches" works in public
   repos owned by a *GitHub Free organization*; a personal-account repo on Free cannot do it.
2. **Ruleset bypass lists** — "actors may only be added to bypass lists when the repository
   belongs to an organization."
3. **Teams as CODEOWNERS targets** — `@$ORG_LOGIN/team-core` resolves only if the team exists
   in the org that owns the repo.

So the transfer in Lab 00 is not cosmetic. It is what makes Labs 05, 07, 09 and 12 real rather
than simulated.

**Two `gh` sessions (same machine).** `gh` stores multiple accounts; commands run against the
active one.

```bash
gh auth login                                  # account 1
gh auth login                                  # account 2 (second terminal)
gh auth switch --user "$TEACHME"               # act as the teammate
gh auth switch --user "$GITHUB_USER"
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr review 42 --request-changes --body "..."
```

This `GH_TOKEN="$(gh auth token --user <account>)"` pattern is exactly how a real **service-account
reviewer bot** is wired, so it is taught as production-relevant, not as a lab trick.

---

## 5. Repository layout (final)

```
xghcollab/
├── src/                                  # ── THE PRODUCT ──────────────────────────
│   ├── domain/
│   │   ├── order.ts                      #   Order, OrderLine, createOrder
│   │   ├── pricing.ts                    #   subtotal → discount → tax
│   │   ├── tax.ts                        #   regional tax table
│   │   └── discount.ts                   #   discount rules
│   ├── application/
│   │   ├── placeOrder.ts                 #   use case
│   │   └── exportReport.ts               #   use case (introduced in Lab 01)
│   ├── infra/
│   │   ├── orderRepository.ts            #   port
│   │   ├── inMemoryOrderRepository.ts    #   adapter
│   │   ├── logger.ts
│   │   └── config.ts
│   └── index.ts
│   └── **/*.test.ts                      #   Vitest, colocated
│
├── docs/                                 # ── ARTIFACTS THE WORK PRODUCED ──────────
│   ├── adr/                              #   ADR-0001-*.md  (ADR/MADR convention)
│   ├── api/                              #   API reference for new endpoints
│   ├── runbooks/                         #   release.md · hotfix.md · rollback.md
│   └── onboarding/                       #   "ship your first PR" for a new joiner
│
├── curriculum/                           # ── ARTIFACTS THE TRAINING PRODUCED ───────
│   ├── README.md                         #   how to use the curriculum; the ⧉ banner
│   ├── setup.md                          #   the 00 lab runbook
│   ├── enterprise-mapping.md             #   GHE feature → emulation → fidelity gap
│   ├── feature-glossary.md               #   breadth of GitHub collaboration features
│   ├── toolchain.md                      #   required + good-to-have tooling
│   ├── specs/                            #   design docs (this file lives here)
│   └── labs/
│       ├── 00-setup/                     #   provisioning + verification (prereq)
│       │   ├── README.md  hints.md  verify.sh
│       ├── 01-issue-to-pr/
│       │   └── ...
│       ├── 12-governance-drill/
│       └── verify-all.sh
│
├── .github/
│   ├── workflows/                        #   ci.yml · release.yml · codeql.yml · security.yml
│   ├── ISSUE_TEMPLATE/                   #   bug_report.yml · feature_request.yml · config.yml
│   ├── PULL_REQUEST_TEMPLATE.md
│   ├── CODEOWNERS
│   └── rulesets/                         #   ruleset JSON — policy as code, versioned
│
├── .devcontainer/                        #   Codespaces-ready dev environment
├── .gitattributes                        #   * text=auto eol=lf  (Windows-proof)
├── .gitignore
├── package.json  pnpm-lock.yaml  tsconfig.json  eslint.config.js  .prettierrc
└── README.md                             #   the product README (a work artifact)
```

---

## 6. The substrate: `orders-api`

A deliberately small but *real* TypeScript service (ESM, Node 24, strict `tsconfig`, Vitest). Small
enough to hold in your head; real enough that CI, linting, coverage, and review all behave as they
would on a real service.

### Intentionally planted flaws

Each flaw is planted **by a specific lab**, not shipped in the seed — the repo starts clean, and each
defect appears as a natural byproduct of the work, then gets found and fixed by a later lab. This
is what makes the security lab real rather than theatrical.

| Flaw | Planted in | Found and fixed in |
|---|---|---|
| Tax-rounding off-by-one-cent bug in `pricing.ts` | Lab 01 (feature work) | Lab 04 (reviewer catches it) |
| `any` in a public signature; ESLint violations | Lab 01 | Lab 06 (CI gate) |
| A deliberately failing test | Lab 06 | Lab 06 (watch red → fix → green) |
| A flaky test (random-dependent) | Lab 06 | Lab 06 (CI flake triage) |
| CSV-injection in `exportReport.ts` (unquoted cell escaping) | Lab 01 | Lab 11 (CodeQL / Semgrep) |
| A hardcoded credential in a config fallback | Lab 08 | Lab 11 (**secret-scanning push protection blocks the push live**) |
| An outdated dependency with a known advisory | seed (`package.json`) | Lab 11 (Dependabot opens the PR) |

The "hardcoded credential" flaw is the highlight of Lab 11: because the repo is public, GitHub's
secret-scanning push protection is already enabled and will **actually reject the push**. The
learner experiences the policy, not a description of it.

---

## 7. The lab series

Format of every lab, identical so the learner never re-reads instructions:

```
labs/NN-name/
  README.md   →  SCENARIO · TASKS · COMMANDS · SUCCESS CRITERIA
                 WHAT THIS SOLVES (→ discussion theme) · ENTERPRISE REALITY
  hints.md    →  3 escalating levels of nudge. Never the answer.
  verify.sh   →  asserts the GitHub-side state actually changed
```

`verify.sh` is written in POSIX-ish bash and runs under Git Bash on Windows. It uses `gh api` to
assert real GitHub state (a ruleset exists, an environment has protection, a PR is merged, a
deployment exists) — not local file existence. `curriculum/labs/verify-all.sh` runs them all.

Each lab's README ends with a **"Resume point"** line giving the SHA to `git reset --hard` to if
the learner wants to redo the lab.

---

### Lab 00 — Provision the environment *(prerequisite, ~45 min)*

**Scenario.** You just joined Northwind Trading. IT gave you a GitHub account; the platform team
handed you a repo and a wiki page nobody updated. Get access to the right things, no more, no less.

**Tasks.**
1. Read `curriculum/setup.md` and follow it: create the org `$ORG_LOGIN` (derived from your own
   account); create teams
   `team-core`, `team-platform`, `team-web`; create the 3 sibling repos; invite the teammate
   account to the org and to `team-core`; transfer `xghcollab` into the org; `git remote set-url`.
2. **Provision the teammate account** (see §9): second email, display name
   `Alex (teammate simulator)`, 2FA on, second browser profile, `gh auth login`, `gh auth switch`.
3. **Least-privilege drill.** Give the teammate `Triage` on `web-app` and `Push` on `xghcollab`.
   As the teammate, try — and fail — to (a) push code, (b) merge a PR, (c) change repository
   settings. Record what each permission level could and could not do.
4. **Write** `docs/onboarding/01-first-week.md` — the onboarding guide you'd hand the next joiner,
   now that you know what confused you.

**What this solves.** *Visibility* and *enforceability* start with permission boundaries. The
lesson: access is granted deliberately, per team, and is auditable — not by direct-repo invites
scattered across twelve people.

**Enterprise reality.** On real GHE this is EMU + IdP group mapping + SSO, not manual invitations.
Your manual `gh api` calls are the stand-in.

---

### Lab 01 — Issue → branch → pull request *(~60 min)*

**Scenario.** The product manager files issue *"Export order report as CSV"*. Pick it up.

**Tasks.**
1. From `.github/ISSUE_TEMPLATE/feature_request.yml`, open an issue as the PM. Fill it properly;
   note how the template's fields differ from a blank issue.
2. Label it (`enhancement`), assign it to yourself, comment with your implementation plan.
3. `git switch -c feat/42-export-report` off `main`. Commit with a **conventional commit**
   message. This will be enforced twice before you are done: locally by `commitlint` in CI from
   Lab 06, and by the *platform itself* from Lab 05, via a commit-message ruleset that rejects
   non-conforming commits at push time. Anticipate it now.
4. Implement `exportReport.ts` **with the planted flaws** (CSV-injection cell escaping is missing;
   an `any` slips in). Add unit tests — they will pass; the flaws are subtler than they look.
5. Push, open a PR from the PR template. Reference the issue with `Fixes #42`.
6. Merge it.

**What this solves.** *Visibility.* One canonical entry point per unit of work; the link from
requirement → code → closure is machine-followable, which is what makes the traceability in Lab 12
possible.

**Enterprise reality.** On GHE the PR body auto-fills a template, the branch name is often validated
by a naming convention, and required-issue-links can be *enforced* rather than conventional.

---

### Lab 02 — Triage and discuss *(~60 min)*

**Scenario.** Support escalated 5 issues overnight. One is a design question nobody has agreed on
yet. The PM wants a "what are we doing about X" thread that isn't a task.

**Tasks.**
1. **Discussion first.** Open a **Discussion** in the repo (currently disabled — enable it) with
   category *RFC*: *"Polling vs SSE for export status?"*. Post a reply; note that Discussions
   accept no assignee, no due date, and no close.
2. **Contrast with Issues.** Open an issue that is a task, and note the structural differences
   (assignee, milestone, state reason, `Fixes #` linking, closure automation).
3. **Triage the 5 support issues.** Apply a label taxonomy (`bug`, `P1`/`P2`, `needs-repro`,
   `duplicate`, `good-first-issue`). See which labels exist by default vs. which you must create.
4. **Milestone.** Create milestone `v1.4` with a due date. Attach issues. Read the milestone's
   "12/18 closed" rollup. Note what happens to items past the due date.
5. **Produce an artifact.** Write `docs/adr/ADR-0001-export-status-transport.md` recording the
   Discussion outcome — context, decision, consequences, alternatives. This is the Discussion's
   *product*: a decision that survives the chat.
6. Close the duplicate via a `duplicate` label + a comment referencing the canonical issue — the
   duplicate-finding workflow.

**What this solves.** *Visibility + traceability.* Open-ended questions don't belong in the task
list; decisions must outlive the chat window.

**Enterprise reality.** GHE adds org-level Discussions (one forum across every repo — the
"decision archive" pattern), Discussion categories per repo, and Decision Records that can be
narrowed to an org-level forum.

---

### Lab 03 — The iteration board *(~60 min)*

**Scenario.** Sprint planning. The lead wants one board spanning the team's work, visible without
asking anyone.

**Tasks.**
1. Create a **Projects v2** board. Add the issues and PRs from Labs 01–02 — by hand, then by
   `gh project item-add`.
2. Add **custom fields**: `Status` (single select: Todo / In Progress / In Review / Done),
   `Iteration` (iteration field with dates), `Estimate` (number).
3. Create two iterations; move items between them; set the second iteration's dates to a sprint.
4. Build a **view** filtered to "Iteration = Sprint 1 AND Status ≠ Done"; sort by Estimate.
5. **Automate the status transition**: make the board's `Status` field update automatically when a
   linked item closes (or implement it as a workflow the learner triggers). GitHub turns two
   built-in workflows on when a board is created — **Item closed** and **Pull request merged** —
   and both set `Status` to `Done`; the learner watches one fire rather than dragging the card.
   (This replaced an earlier instruction to "observe what the board does when you merge the PR from
   Lab 01": Lab 01's PR is merged in Lab 01, so there is no merge left to observe.)
6. Save the board's URL. Note it is per-project, not per-repo.

**What this solves.** *Visibility.* "Who's doing what, by when" without asking in standup — and
crucially, the board is *derived* from issues and PRs, so it cannot drift out of sync the way a
spreadsheet does.

**Enterprise reality.** GHE adds **organization-level** Projects that aggregate across every repo
in the org — the actual answer to "our four teams each have their own board".

---

### Lab 04 — Code review, both sides *(~75 min)*

**Scenario.** Your Lab 01 PR is up. Review it properly — then take the other seat and review
*theirs*.

**Tasks.**
1. **You are the author.** Push a follow-up commit to `feat/42-export-report` that introduces the
   tax-rounding bug.
2. **You are the reviewer.** Switch to the teammate account (`gh auth switch --user $TEACHME`).
   Read the diff (`gh pr diff`, `gh pr view`). Leave an **inline review comment on the exact line**
   (`gh pr comment --file ... --line N` or the web UI). Submit a review:
   `gh pr review 42 --request-changes --body "..."`.
3. **Author responds.** Switch back. Reply in the thread. Push a fix commit that changes the
   rounding logic. Push again.
4. **Reviewer approves.** Teammate runs `gh pr review 42 --approve`. Watch the merge button
   transition. Merge.
5. **Learn the rule.** Try `gh pr review 42 --approve` as the author — GitHub rejects it. Read the
   error. Explain in one sentence why the platform enforces this and what that implies for a team
   of one.
6. **Learn the escape hatch.** As repo admin, `gh pr merge 42 --admin` — under
   classic branch protection this works and is recorded; under a ruleset (Lab
   05) it is refused, and only an actor listed in `bypass_actors` may merge.
   Note the bypass entry that
   appears in the audit trail. You will hunt for it in Lab 12.

**What this solves.** *Enforceability.* Review becomes a gate with a state machine, not a favor
someone can wave through because they are senior or in a hurry.

**Enterprise reality.** GHE adds required reviewers per path (CODEOWNERS — Lab 07), dismiss-stale-
reviews-on-push, suggestion commits, and a **merge queue** that re-tests each PR against the
current `main` before merging it. Merge queue is the single most important Enterprise-only
feature here: it fixes "the PR was green when it was opened, but `main` moved underneath it."

---

### Lab 05 — Make the rules real *(~75 min)*

**Scenario.** A senior engineer pushed straight to `main` last night and broke the build. Make
that impossible.

**Tasks.**
1. Write `.github/rulesets/main.json` — a **ruleset as code**: require a pull request, require
   approvals, require status checks, block force-push, delete the branch on merge. Version it in
   git: the policy is reviewable like any other artifact.
2. Apply it with `gh api repos/$REPO_SLUG/rulesets`.
3. **Test each wall**:
   - `git push origin main` → rejected. Read the error; note the bypass hint.
   - `git push --force origin main` → rejected.
   - Delete a merged branch → rejected.
   - `gh pr merge --admin` → **rejected.** Rulesets apply to administrators too;
     the only exemption is an explicit `bypass_actors` entry. Classic branch
     protection has an "include administrators" toggle, and there `--admin` *is*
     allowed — and recorded.
4. **Restrict who can push.** Enable "restrict who can push to matching branches" so only
   `team-platform` may push to `main`. Then try to push as the teammate (who is in `team-core`
   only) → rejected. **Notice why this works at all:** push restrictions are available in public
   repos owned by a *GitHub Free organization* — they are **not** available in a personal-account
   repo on the Free plan. The org transfer in Lab 00 is what unlocked this.
5. **Bypass lists.** Add the on-call account to the ruleset's bypass list, then exercise the
   bypass. Notice the docs rule: *actors may only be added to bypass lists when the repository
   belongs to an organization*. Again — only possible because the repo is in the org. **Every
   bypass is recorded**, which Lab 12 will prove.
6. **The aggregation rule — and the trap that costs you a 23:40 incident.** Create a *second*
   ruleset targeting `hotfix/**` with looser settings (1 approval, no status checks).
   **Predict, then verify**, what happens to a PR from `hotfix/x` → `main`:
   > A ruleset targeting `hotfix/**` governs pushes to the hotfix branch and PRs **into** hotfix
   > branches. It does **not** relax the rules on `main`. Rulesets have no priority: all applicable
   > rules aggregate, and **the most restrictive wins**. A looser ruleset can never relax a
   > stricter one.
   Lab 09 opens this exact trap at 23:40. Predicting it correctly now is the difference.
7. **Enforce commit messages with the platform.** Add a commit-message rule requiring Conventional
   Commits. Push a commit with a non-conforming message → rejected. This is "convention" becoming
   "enforcement" in its purest form, and it costs nothing.
8. **Contrast with branch protection** (legacy): `gh api repos/.../branches/main/protection`. Read
   what rulesets do that branch protection cannot: pattern matching with `fnmatch`, multiple
   rulesets applying to the same branch simultaneously, commit-metadata rules, and tiering
   enforcement on/off without deleting the ruleset. (Only *one* branch protection rule can apply
   at a time — that restriction does not apply to rulesets.)
9. Write the policy rationale into `docs/runbooks/` — this is the artifact a new engineer reads
   to understand *why* they can't just push.

**What this solves.** *Enforceability.* "Don't push to main" stops being a convention that breaks
under deadline pressure and becomes a platform rule that holds for everyone equally.

**Enterprise reality.** GHE adds **org-wide rulesets** — define once, apply to every repo, with
source-repository inheritance and a required-ruleset mechanism that makes critical repos
unextendable. A required ruleset is the platform-level "you cannot opt out of this policy."

---

### Lab 06 — CI as the gate *(~75 min)*

**Scenario.** Nobody should merge code that doesn't build, lint, test, and scan clean. Also:
there's a test that fails only sometimes, and it has been eroding trust in CI.

**Tasks.**
1. Write `.github/workflows/ci.yml`: install → lint → typecheck → test (with coverage) → build →
   `pnpm audit --audit-level=high` → secret scan. Use a **matrix** (Node 24 + 22). Use caching.
2. Add the failing test and the flaky test. Open a PR. Watch the checks go red.
3. **Wire the gate:** add the CI job names as **required status checks** in the Lab 05 ruleset.
   Observe the merge button disabled with "Expected — Waiting for status to be reported."
4. **Understand required-check semantics** (and the classic footgun): a required check that is
   *never reported* blocks forever, while a check that is *skipped* usually does not. Test both.
5. **Triage the flake.** Diagnose the flaky test (race / time dependence). Fix it properly. Record
   the diagnosis in `docs/runbooks/flaky-test-triage.md`.
6. **Run it locally** with `act` (`act -j lint test`) so you can debug CI without pushing. Note the
   Windows/Docker path-mapping caveats.
7. Lint the workflow itself with `actionlint`. Fix what it finds. Then run `zizmor` over
   `.github/workflows/` and fix the security findings (pin actions to a SHA, etc.).

**What this solves.** *Enforceability*, and the "nobody has to remember" pain point. Quality stops
depending on which developer happened to run the right commands before pushing.

**Enterprise reality.** GHE adds larger runners, self-hosted runner fleets with custom labels and
autoscaling, Actions OIDC (short-lived cloud credentials instead of long-lived secrets), and
required workflows in rulesets. GHE also runs on GHES with self-hosted runners if air-gapped.

---

### Lab 07 — Ownership is code *(~60 min)*

**Scenario.** `src/domain/` is core money logic. A change there should not merge without someone
from the core team looking at it.

**Tasks.**
1. Write `.github/CODEOWNERS`. A team handle must name your organization literally — a file
   committed to git cannot read a shell variable — so substitute `{{ORG_LOGIN}}` with your
   organization's login (`$ORG_LOGIN` from `curriculum/scripts/env.sh`):
   ```
   *                               @{{ORG_LOGIN}}/team-platform
   /src/domain/                   @{{ORG_LOGIN}}/team-core
   /docs/runbooks/                @{{ORG_LOGIN}}/team-platform
   /curriculum/                   @{{ORG_LOGIN}}/team-web
   ```
   Note the ordering rule (last match wins) — deliberately include a rule that is overridden by a
   later one, and prove which one applies.
2. Open a PR touching `src/domain/pricing.ts`. Observe that GitHub **auto-requests** the team
   for review. (The *request* is free-tier. *Requiring* their approval may not be — see below.)
3. **Enforce it.** Turn on "require review from code owners" for `main`. On a **public** repo this
   is available on the Free plan — **verify it empirically** (Lab 00 probes it; the docs place
   this option in the same list as protected branches, which are Free for public repos). Open the
   PR from step 2 and confirm the merge button stays disabled until a `team-core` member approves.
4. **Then build the check the native rule *cannot* express.** Native code-owner review does not
   stop a team member from approving their own team's code when they are also the PR author.
   Write a `codeowner-approval` CI job that parses CODEOWNERS, computes which paths the PR
   touched, and fails unless an approving review came from an owner **who is not the PR author**.
   This is a real production pattern, not a workaround — teams need it even on Enterprise, because
   the platform rule is about *paths*, not about *independence of review*.
4. **Also enforce a naming convention** for branches, with the same technique.
5. Write `docs/runbooks/code-ownership.md` explaining the map, who to ask, and how to request an
   exception.

**What this solves.** *Enforceability + traceability.* "The core team owns this" becomes an
enforceable rule instead of a Slack message; and every PR names its accountable owners.

**Enterprise reality.** Code-owner *enforcement* in rulesets is an Enterprise feature. On Free/Team
you get auto-requesting only, so the self-built CI check is the correct and genuinely useful
workaround — many companies implement exactly this.

---

### Lab 08 — Release, gated by a human *(~75 min)*

**Scenario.** Merging to `main` should ship to staging automatically. Production must never ship
without a human saying yes.

**Tasks.**
1. Write `.github/workflows/release.yml`: build → test → package → deploy to **staging**
   automatically; deploy to **production** behind an environment gate.
2. Create environments `staging` and `production` via `gh api`. Add a **required reviewer** to
   `production`; add a **deployment branch policy** (only `main` may deploy). Note that
   environment protection rules are available for public repos on the Free plan.
3. Deploy to staging; watch the deployment appear in the environment's deployment history.
4. Trigger the production deployment. **The workflow pauses**, waiting for a reviewer. Observe the
   pending deployment, then approve it as the teammate. Watch it complete.
5. **Trigger it by accident**: start a production deploy without intending to, and observe it
   sitting in "waiting for approval". Then reject it. This is the "no accidental release" lesson,
   experienced rather than described.
6. Publish a **GitHub Release** with auto-generated notes; use `gh release create`.
7. Write `docs/runbooks/release.md` — the release runbook a 2am on-call person follows.
8. **Plant the flaw:** add a hardcoded credential to the config fallback. Commit it. (Do not push
   yet — Lab 11 handles it.)

**What this solves.** *Enforceability* at the deployment boundary. "Don't release without approval"
becomes a platform gate; and the release process itself is documented in code and in a runbook
rather than in one person's memory.

**Enterprise reality.** GHE adds deployment branch policies, custom deployment protection rules
with apps, deployment "environments" with more granular rules, and audit-log integration for
"who approved the production deploy at 3am".

---

### Lab 09 — The hotfix path *(~75 min)*

**Scenario.** It is 23:40. Production is throwing errors. `main` is mid-sprint and not releasable.
Fix it now — without pretending the emergency didn't happen, and without tearing down governance
for everyone else.

**Tasks.**
1. **Predict first.** Before touching anything: there is a ruleset on `main` (1 approval + status
   checks) and a looser ruleset on `hotfix/**`. The on-call engineer opens a PR from
   `hotfix/42-tax-rounding` → `main`. **Will the looser ruleset apply?** Write the answer down
   before you check.
   > It will not. A ruleset targeting `hotfix/**` governs pushes to the hotfix branch and PRs
   > **into** hotfix branches. It does not relax the rules on `main`. Rulesets have no priority:
   > all applicable rules aggregate and **the most restrictive wins**. A looser ruleset can never
   > relax a stricter one.
   Lab 05 step 6 already showed this. Now it costs you an incident.
2. **Use the mechanism that actually works — the bypass list.** The `main` ruleset has a bypass
   list (org repos only). Add the on-call account. Ship the hotfix. **Every bypass is recorded** —
   find yours in the audit trail in Lab 12. That record is the difference between "we shipped
   fast" and "we shipped fast, and anyone can prove exactly who authorised it".
3. **Or don't merge to `main` at all.** The other real answer: ship the fix from the hotfix branch
   *without* merging into `main` — cut a release from the hotfix branch, deploy it, and let `main`
   catch up later. Implement this path and compare it to step 2. Which would your team prefer, and
   what does each cost?
4. **Reconcile.** The sprint branch now lacks the fix. Open a PR `main` → your sprint branch (or
   cherry-pick) and land it *after* the sprint work is done. Explain why cherry-picking during an
   active sprint causes conflicts, and what the ordering rule is.
5. **Write the runbooks.** `docs/runbooks/hotfix.md` and `docs/runbooks/rollback.md`. The hotfix
   runbook must answer: who may authorise a bypass, how is that authorisation recorded, and what
   is the reconciliation step.
6. **Contrast with the modern answer.** Merge queue (Team/Enterprise) exists precisely to make
   "main moved underneath my PR" safe — it re-tests each PR against the current `main` before
   merging. Read what it would and would not have solved here, and why it is not itself a hotfix
   mechanism. Note that the API surface for it is present in the CLI; **the plan, not the API, is
   the gate.**

**What this solves.** *Enforceability without paralysis.* Emergency and routine changes each follow
their own track; governance is fast where it must be fast and strict where it must be strict.

**Enterprise reality.** GHE's merge queue and required workflows handle the "main moved underneath
the PR" case that a ruleset with a hotfix exception alone does not.

---

### Lab 10 — InnerSource: reuse across teams *(~75 min)*

**Scenario.** `web-app` needs the tax table that already exists in `platform-api`. Duplicating it
is forbidden. You are not on that team. What now?

**Tasks.**
1. **Search before you build.** Use `gh search code` / `gh search repos` across the org to find
   the existing implementation. Record the search you ran and what you found. (In a real enterprise
   this is why *Internal Repositories* — org-wide read access to every repo — exists.)
2. **Open an issue in the source repo** proposing the change, not a surprise PR. Link it to the
   consuming repo's issue. This is the InnerSource courtesy norm: propose, then contribute.
3. **Open a cross-repo PR**: branch in `platform-api` → target `main` in `web-app`. Both repos are
   in the same org and you have push access to both, so GitHub allows it. Use `gh pr create
   --repo $REPO_WEB_APP --head $ORG:feat/42-export-report`.
4. Get the `team-core` reviewer to approve.
5. **Publish for real consumption.** Rather than copy-paste, publish the shared code: a GitHub
   **Package** (npm registry via GitHub Packages) or a git submodule / pnpm workspace. Prove the
   consumer installs and imports it.
6. Write `docs/api/` reference for the shared module, plus a note on how a consumer is expected to
   propose changes back upstream.
7. **Reflect:** which of the three repo-level rules would break if `platform-api` were in a
   different org? (Answer: cross-repo PRs, org-level rulesets, org Projects aggregation, org
   Discussions.) That is exactly why enterprises keep everything in one org.

**What this solves.** *Visibility + reuse.* Code stops being invisible across team boundaries; the
cost of contributing upward becomes the same as contributing to your own team.

**Enterprise reality.** GHE adds Internal Repositories (org-wide read, write only for the owning
team) and advanced visibility policies. The cross-repo PR and the shared-package publish are both
real on the Free plan.

---

### Lab 11 — Supply chain and secrets *(~75 min)*

**Scenario.** "Security review" is a meeting on someone's calendar. Replace it with something
that runs on every commit.

**Tasks.**
1. **Enable and run CodeQL** for JavaScript/TypeScript (free on public repos). It will find the
   **CSV-injection** flaw in `exportReport.ts` from Lab 01. Triage it: fix it, write a test that
   fails without the fix, and note the triage in the PR.
2. **Dependabot.** Enable it. It will open a PR for the outdated dependency seeded in
   `package.json`. Review it, run it, merge it. Then configure a `dependabot.yml` with a weekly
   schedule and grouping rules (e.g. group all `patch` bumps for `eslint` into one PR).
3. **Secret scanning push protection — live.** Push the hardcoded credential planted in Lab 08.
   **GitHub rejects the push.** This is the centerpiece: the policy physically prevents the
   mistake. Then move the credential to environment configuration, commit a `.env.example`, and
   push successfully.
4. **Add `osv-scanner` and `gitleaks` to CI.** Run them locally first. Fix the findings.
5. **Add a custom Semgrep rule** for a rule the built-in scanners do not cover — for example,
   "no `console.log` left in `src/application/`". Write it as a file in `.semgrep/`, run it,
   wire it into `ci.yml`, and watch it fail on a deliberate violation.
6. **SBOM + provenance.** Generate an SBOM with `syft` and attach it to the release. Discuss what
   that gives an enterprise during an incident.
7. Write `docs/runbooks/security-incident.md` — what you do when a secret *does* leak (rotate
   first, then remove; assume it was harvested).

**What this solves.** *Enforceability*, in the dimension where "someone must remember" is most
dangerous. The push-protection block is the single most convincing moment in the whole
curriculum: policy enforced by the platform, not by a checklist.

**Enterprise reality.** GHE adds the full **GitHub Advanced Security** suite (CodeQL with more
packs, secret scanning across the org, dependency review on PRs, push protection on private
repos), immutable releases, artifact attestations, and reusable workflows at org level.

---

### Lab 12 — Governance and the audit trail *(~75 min)*

**Scenario.** "Audit time." Someone asks: *who changed `src/domain/pricing.ts` in the last 90 days,
who reviewed it, was any gate bypassed, and what was deployed to production?* No spreadsheets. No
Slack archaeology. You have an afternoon.

**Tasks.**
1. **Reconstruct.** Write `curriculum/scripts/audit-trail.sh` that uses `gh api` to assemble the
   answer from: issues, PRs, reviews, merged-by, review-requested reviewers, workflow runs,
   environment deployments, and ruleset bypasses. Output a table.
2. **Answer the audit questions** with it:
   - Which PRs touched `src/domain/` in the last 90 days, and who approved each?
   - Which merges used `--admin` (gate bypass), and who did it?
   - Which commits reached production, and which environment approval unblocked each?
3. **Emit the product artifact.** Write `docs/adr/ADR-0002-release-governance.md` recording the
   governance model: which rulesets exist, who can bypass them, and the emergency path.
4. **Offboarding drill (the EMU stand-in).** Remove the teammate from the org and all teams via
   `gh api`. Revoke their token. Prove access is gone by trying an action as them. Then re-invite
   them. Write `docs/runbooks/offboarding.md` — the checklist a real enterprise runs when
   someone leaves. Note that on GHE with EMU, this is *automatic* on IdP deprovisioning; without
   EMU, "they still had access to three repos" is a real and common incident.
5. **Doc provenance audit.** Every file under `docs/` must carry a `<!-- produced-by: Lab NN -->`
   footer. Find any that do not. This closes the loop on §12.
6. **Write the governance summary** — a one-page answer to "how is change controlled in this
   repository, and who can override it?"

**What this solves.** *Traceability.* Requirement → code → review → approval → deployment → release
is one query, not a week of archaeology. This is the payoff lab: it proves that the mechanisms
taught in Labs 01–11 produce an auditable system.

**Enterprise reality.** GHE adds the **org audit log UI** (90-day standard, 180-day with
Compliance), SAML SSO, EMU, and IP allow lists. Your `gh api` script is the hand-rolled equivalent
— which is itself a lesson: enterprises buy the platform feature to get this for free and reliably.

---

## 8. Enterprise emulation and the fidelity matrix

`curriculum/enterprise-mapping.md` is **written from empirical API probes performed during Lab 00**,
not from recollection. Each row records: the feature, what it does, what we emulate, the fidelity
gap, and what a real GHE org would need.

The baseline below was **verified against GitHub's published plan documentation on 2026-12-11**
(sources in §8.1). Lab 00 re-verifies each row against the live API, because plan gating is the
kind of thing that changes without notice.

| Feature | Plan reality | How the curriculum handles it |
|---|---|---|
| Issues, issue types, sub-issues, dependencies | Free | Real, fully exercised |
| Discussions | Free (repo + org) | Real; org-level shown on the 3 org repos |
| Projects v2, custom fields, iterations, views | Free (repo + org) | Real; org-level aggregation shown on the 3 org repos |
| Milestones | Free | Real |
| Pull Requests, PR templates, draft PRs | Free | Real |
| Code review, inline comments, threads | Free | Real, both sides, with a second account |
| Branch protection | Free for public repos | Real; taught alongside rulesets |
| Rulesets (repo-level) | Free for public repos | Real — Labs 05, 09 |
| Rulesets — commit-message / commit-metadata rules | Free for public repos | Real — Lab 05 step 7 |
| Rulesets — **org-wide, targeting many repos** | **Team / Enterprise** | **Not available on a Free org.** Lab 05 shows the API rejecting an org-level ruleset, then demonstrates the pattern the Enterprise feature automates: *one ruleset JSON, applied to every repo by script*. That script is exactly what enterprises without org rulesets run. |
| Rulesets — bypass lists | **Org repos only** | Real — Labs 05, 09, 12. Another direct payoff of the org transfer. |
| Branch push restrictions ("restrict who can push") | **Free org, public repos only** — *not* personal-account repos | Real — Lab 05 step 4. A personal repo on Free cannot do this at all. |
| Required code-owner review | Available on **public** repos on Free (verify empirically in Lab 00) | Real — Lab 07. Plus a custom CI check for the rule the native setting *cannot* express (independence of review). |
| Merge queue | Team / Enterprise family | Taught, not emulated — Lab 09 step 6. |
| Actions, environments, required reviewers, deployments | Free for public repos ("deployment protection rules for public repositories") | Real — Labs 06, 08 |
| Release / Packages | Free (500 MB on Free) | Real — Labs 08, 10 |
| CODEOWNERS file | Free | Real — Lab 07 |
| Dependabot alerts, CodeQL, secret scanning + push protection | Free on public repos | Real — Lab 11 |
| Actions OIDC | Free | Optional extension in Lab 08 (no real cloud account needed to demonstrate the shape) |
| Org audit log / audit-log streaming | **Enterprise** | Emulated by `curriculum/scripts/audit-trail.sh` — Lab 12 |
| EMU / automatic deprovisioning | **Enterprise** | Emulated by a real offboarding drill (remove from org + teams, revoke token, prove access is gone) — Lab 12 |
| SAML SSO, SCIM, IP allow list, internal repositories | **Enterprise** | Documented only, with the risk each one addresses |
| Merge conflict / stale-approval / multiple-approver variants | varies | Covered as edge cases inside Labs 04, 05, 09 |

### 8.1 Sources consulted for the plan baseline

- `https://docs.github.com/en/get-started/learning-about-github/githubs-plans` — per-plan feature lists
- `https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches`
  — "Protected branches are available in public repositories with GitHub Free and GitHub Free for
  organizations"; "Actors may only be added to bypass lists when the repository belongs to an
  organization"; "You can enable branch restrictions in public repositories owned by a GitHub Free
  organization…"
- `https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets`
  — "Rulesets are available in public repositories with GitHub Free and GitHub Free for
  organizations"; "A ruleset… applies to a repository **or to multiple repositories in an
  organization for customers on GitHub Team and GitHub Enterprise plans**"; "Only a single branch
  protection rule can apply at a time… This restriction does not apply to rulesets"; and the
  aggregation rule: *"If the same rule is defined in different ways across the aggregated
  rulesets, the most restrictive version of the rule applies."*
- `https://docs.github.com/en/get-started/learning-about-github/githubs-plans` — "120 GitHub Codespaces
  core hours per month", "500 MB GitHub Packages storage", "Deployment protection rules for public
  repositories", "Team access controls for managing groups" (Free for organizations).

**Design principle:** every emulated feature is labelled as emulated *at the point of use* — not
hidden, and not over-explained. The learner should be able to answer "what would GHE do here, and
what would it cost?" after each lab.

---

## 9. Provisioning the teammate account

This is a lesson, taught in `curriculum/setup.md` and executed in Lab 00.

### Why a second account at all

GitHub will not let an account approve a pull request it authored. Code review, "request changes",
CODEOWNERS enforcement, and a multi-actor audit trail are all *about* two parties. A single
account can describe them but not perform them.

### Rules for the simulator account

- Use an email address you control. Plus-addressing (`you+teammate@yourdomain.com`) works.
- Pick a handle that cannot be mistaken for a real person. The default is derived from your own
  handle (`${GITHUB_USER}-mate`), so it cannot collide with anyone else's. **Do not impersonate
  anyone.**
- Set the display name to `Alex (teammate simulator)` so the purpose is self-documenting in
  every screenshot, comment, and review.
- Enable 2FA.
- Keep the account strictly for this training. GitHub's Terms of Service allow one personal
  account per person plus accounts for organizational and automation purposes; a clearly-labelled
  training simulator is the latter kind. **Read the current terms yourself before creating it** —
  they change, and this spec is not legal advice.
- Never give the simulator access to anything that is not this org.

### Provisioning steps

```bash
# 1. Create the account at https://github.com/signup
#    - email: <your-email>+teammate@<your-domain>
#    - username: $TEACHME
#    - display name: Alex (teammate simulator)
#    - enable 2FA

# 2. Second browser profile (so both accounts are signed in at once)
#    Chrome: Settings -> Profiles -> Add  (or use a second browser)

# 3. Teach gh about both accounts
gh auth login                      # account 1
gh auth login                      # account 2, from a second terminal
gh auth status
gh auth switch --user "$TEACHME"
gh auth switch --user "$GITHUB_USER"

# 4. Use a specific account for a single command
GH_TOKEN="$(gh auth token --user "$TEACHME")" gh pr review 42 --approve

# 5. Make the teammate a member of the org and of team-core
gh api --method PUT "orgs/${ORG_LOGIN}/memberships/${TEACHME}" --jq '.state'
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/memberships/${TEACHME}"
```

### Org provisioning

```bash
# Organization creation is NOT available on github.com: there is no POST /orgs in
# the REST API. It is a browser flow - https://github.com/organizations/new
# with the login ${ORG_LOGIN}. (On GHES, POST /admin/organizations exists but is
# restricted to site administrators.)
# teams
gh api --method POST "orgs/${ORG_LOGIN}/teams" -f name=team-core   -f description='Core money logic'
gh api --method POST "orgs/${ORG_LOGIN}/teams" -f name=team-platform -f description='Platform / APIs'
gh api --method POST "orgs/${ORG_LOGIN}/teams" -f name=team-web      -f description='Web clients'
# repos
gh repo create "${ORG_LOGIN}/platform-api" --public
gh repo create "${ORG_LOGIN}/shared-lib"    --public
gh repo create "${ORG_LOGIN}/web-app"       --public
# transfer the lab repo in FIRST - the team grant below requires a repository
# the organization already owns, or it returns 422
gh api --method POST "repos/${GITHUB_USER}/xghcollab/transfer" -f "new_owner=${ORG_LOGIN}"
# grant each team access (route is /teams/{slug}/repos/{owner}/{repo})
gh api --method PUT "orgs/${ORG_LOGIN}/teams/${TEAM_CORE}/repos/${REPO_SLUG}" -f permission=push
git remote set-url origin "https://github.com/${REPO_SLUG}.git"
```

### Risk register for this step

| Risk | Mitigation |
|---|---|
| Account creation hits a captcha / email verification | Expected; use the plus-addressed email and complete verification |
| GitHub flags a second account as abuse | Mitigation is the labelling and the fact that it is used for training. If blocked, the fallback is Lab 04's `--admin`-bypass path, with the fidelity gap documented. |
| Team/repo API names differ from what the API returns | `gh api orgs/$ORG_LOGIN/teams` to discover actual slugs first |
| Transfer changes the local remote | `git remote set-url` immediately after; the old URL redirects permanently |

---

## 10. Toolchain

`curriculum/toolchain.md` carries the full table with install commands for Windows (choco/scoop),
plus the per-platform variants. Summary:

### Required by the labs

| Tool | Why | Install (Windows) |
|---|---|---|
| `gh` | Everything | already installed |
| `act` | Run Actions locally without pushing | `choco install act` (or `scoop install act`) |
| `actionlint` | Lint workflow YAML | `go install github.com/rhysd/actionlint/cmd/actionlint@latest` |
| `zizmor` | Finds Actions security anti-patterns | `pip install zizmor` (or `uvx zizmor`) |
| `gitleaks` | Secret scanning | `choco install gitleaks` |
| `osv-scanner` | Dependency CVE scan | `go install github.com/google/osv-scanner/cmd/osv-scanner@latest` |
| `semgrep` | Custom SAST rules | `pip install semgrep` |
| `lefthook` | Cross-platform git hooks | `pnpm add -D lefthook` |
| `commitlint` | Enforce conventional commits | `pnpm add -D @commitlint/cli @commitlint/config-conventional` |
| `changesets` | Version + changelog automation | `pnpm add -D @changesets/cli` |

> `go install` puts binaries in `$(go env GOPATH)/bin` — `%USERPROFILE%\go\bin` on
> Windows, `$HOME/go/bin` on macOS and Linux. It must be on `PATH`. Never
> hard-code the path: it depends on the account, not on the repository.

### Good-to-have suggestions (the "add more tool chains" ask)

**P1 — high value, low cost**

| Tool | Value |
|---|---|
| **GitHub Codespaces** | Free tier: 120 core-hours/month on a personal account. With `.devcontainer/devcontainer.json`, it gives a reproducible enterprise-style dev environment and a second cloud surface. Fits Lab 00 perfectly. |
| **Renovate** | Dependency updates as data, with a policy file (`renovate.json`) — the "policy as code" idea applied to dependencies, complementing Dependabot. |
| **`gh` extensions** | `gh extension install dlvhdr/gh-dash` (TUI dashboard for PRs/issues), `gh extension install cli/gh-skyline` (3-D repo visualization — a genuinely good *onboarding* artifact for Lab 00/12), `gh extension install seachicken/gh-poi` (opinionated issue/PR management). Discover more with `gh extension search <term>`. |
| **`syft`** | SBOM generation — turns "what was in that release?" into a query. Pairs with `cosign` for artifact signing. |
| **`cosign`** | Sign build artifacts; the basis of SLSA-style provenance. |
| **`sops` + `age`** | Encrypt a secrets file in-repo instead of `.env` sprawl — the professional answer to Lab 11's finding. |
| **`delta`** | A readable `git diff` pager. Small change, large quality-of-life effect over 12 labs. |
| **`bat`** | `cat` with syntax highlighting. Same argument. |

**P2 — explore if you want to go deeper**

| Tool | Value |
|---|---|
| **Danger JS** | PR review automation: post a summary comment on every PR. It is the classic enterprise "AI/lint bot" pattern. |
| **`act` + local registry** | Fully offline Actions execution. |
| **`jj` (Jujutsu)** | An alternative VCS — worth a detour for how commit identity and history rewriting differ. |
| **`kustomize` / `helm`** | Deployment-shape tooling for Lab 08's runbooks. |
| **SonarQube / `semgrep ci`** | Deeper static analysis and SAST-as-a-service. |
| **Renovate's `customManagers`** | A deep dive into dependency policy. |

**Free-tier platform features to enable (not tools, but worth knowing)**

- Unlimited Actions minutes on **public** repos.
- CodeQL, secret scanning + push protection, Dependabot — free on public repos.
- Pages, Packages, Codespaces free tier.
- `gh` is already authenticated with `repo` and `workflow` scopes — the `workflow` scope is exactly
  what lets the labs push `.github/workflows/**` changes.

---

## 11. Verification strategy

Each `labs/NN-*/verify.sh` asserts **GitHub-side state** via `gh api`. Examples of what they check:

- Lab 00: the org exists; the 3 teams exist; the teammate is a member of `team-core`; the lab repo
  lives in the org; `gh auth status` lists both accounts.
- Lab 05: a ruleset exists on the repo; it targets `refs/heads/main`; it has a `pull_request`
  rule; it has a `required_status_checks` rule.
- Lab 07: `CODEOWNERS` exists and parses; a PR touching `/src/domain/` requested the expected
  reviewers.
- Lab 08: the `production` environment exists with a `required_reviewers` protection rule; a
  deployment to `production` succeeded and appears in the deployment history.
- Lab 12: the audit script runs and produces a non-empty table containing the Lab 01 PR and the
  Lab 04 admin bypass.

Each script prints `PASS`/`FAIL` per assertion with the actual value on failure, and exits non-zero
on failure. `curriculum/labs/verify-all.sh` runs them in order and summarises.

---

## 12. Documentation separation convention

**The rule, stated once:**

> If a document is produced by **doing the work** → it belongs in `docs/`.
> If a document explains **the exercise or the platform** → it belongs in `curriculum/`.

### Layout

| Path | Producer | Purpose | Examples |
|---|---|---|---|
| `docs/` | the work | artifacts a real enterprise repo would hold | ADR, API reference, runbooks, onboarding guide, product README |
| `curriculum/` | the training | how to learn; how the platform works | lab READMEs, hints, verify scripts, glossary, mapping, toolchain |
| `.github/` | the work | collaboration configuration | workflows, templates, CODEOWNERS, rulesets |

`curriculum/README.md` states plainly: *"This directory is a training overlay. A real enterprise
repository would not contain it — delete it before your repo goes to production."* That line is
itself a teaching moment about what is product and what is scaffolding.

### Mechanical markers

- Every file under `curriculum/` opens with:
  `> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.`
- Every file under `docs/` closes with a provenance footer:
  `<!-- produced-by: Lab 04 — code-review -->`
- Lab 12 greps for missing footers and fails if any file under `docs/` lacks one.

This gives a machine-checkable answer to "which part of this repo is the deliverable, and which part
is the training?" — and it doubles as provenance practice, which enterprises genuinely want.

---

## 13. Platform-specific notes

- **Windows + Git Bash.** All `verify.sh` scripts are POSIX-ish bash and run under Git Bash. Use
  forward slashes; avoid `sed -i` GNU-only flags in favour of portable forms.
- **Line endings.** `.gitattributes` with `* text=auto eol=lf` prevents CRLF churn in `.sh` and
  `.yml` files on Windows.
- **Reproducible installs.** `package.json` pins `"packageManager": "pnpm@<version>"`; CI uses
  Corepack. `pnpm-lock.yaml` is committed and CI runs `--frozen-lockfile`.
- **`act` on Windows** needs Docker Desktop and has path-mapping caveats; the labs use it for
  debugging, never as the only path.
- **Ruleset rule types.** The rulesets API's pull-request rule is `pull_request`. There is no
  `required_pull_request` type — an earlier draft of this spec used that name, and it was
  corrected on 2026-12-14. The plan was right about this all along.
- **CI minutes** are unlimited on a public repo, so labs can be re-run freely.
- **Windows Defender / long paths** — keep the repo path short; the current path is fine.

---

## 14. Risks and mitigations

| Risk | Likelihood | Mitigation |
|---|---|---|
| Teammate account blocked at signup (captcha/email) | Medium | Fallback: Lab 04's `--admin`-bypass path, with the fidelity gap documented in `enterprise-mapping.md` |
| A Free-plan feature behaves differently than assumed | Medium | The plan baseline in §8 was **verified against GitHub's published documentation on 2026-12-11**, not assumed — and Lab 00 re-probes every capability against the live API, writing the real matrix into `enterprise-mapping.md`. Three corrections found during design are recorded below so they are not re-introduced later. |
| Org-wide rulesets are unavailable on a Free org | **Certain** | Known plan gap, not a risk. Lab 05 demonstrates the API rejecting an org-level ruleset, then teaches the script-based pattern the Enterprise feature automates. |
| The learner does the labs out of order and hits a broken gate | Medium | Each lab lists its prerequisites; `verify-all.sh` reports the first failing lab; a per-lab "Resume point" SHA enables reset |
| Labs take longer than 60 minutes each | Medium | `hints.md` has escalating levels so a stuck learner can skip ahead; the estimate is explicitly a target, not a gate |
| The curriculum's own repo becomes messy (many branches, PRs, labels) | High | One branch per lab, deleted on merge (Lab 05 turns on auto-delete); labels are namespaced (`lab:01` … `lab:12`) so cleanup is one command |
| Tool installs fail on Windows | Medium | Every tool has a fallback: run it in CI via a pinned action, or via Docker, or via `npx`/`pipx`/`uvx` |
| The service's code distracts from the GitHub mechanics | Medium | The service is deliberately tiny (< 400 lines); lab READMEs keep code tasks to a minimum and always state the GitHub lesson explicitly |

---

## 15. Out of scope

- Real cloud deployment (no AWS/GCP/Azure account is created). Lab 08 deploys to *environments*,
  which is the GitHub-side mechanism; the "app" that is deployed is a tarball.
- Billing, seat management, and the enterprise sales surface.
- Migrating from GitLab/Bitbucket/Azure DevOps — mentioned in `feature-glossary.md` for context
  only.
- Writing the `orders-api` product beyond what the labs need.

---

## 16. Acceptance criteria

The curriculum is complete when:

1. `curriculum/labs/verify-all.sh` passes for all 12 labs **after a clean run from Lab 00**.
2. Every lab README contains: scenario, tasks, exact commands, success criteria, "What this
   solves", "Enterprise reality", and a "Resume point" SHA.
3. Every lab has a `hints.md` with three escalating levels and a `verify.sh` with non-empty
   assertions.
4. `curriculum/enterprise-mapping.md` exists, every row was verified by an actual API probe during
   setup, and it retains the doc-verified baseline from §8 with its source URLs. It must record
   three corrections found during design, so they are not silently reintroduced:
   - **Org-wide rulesets are Team/Enterprise**, not available on a Free org.
   - **Required code-owner review is available on public repos on Free** (not Team/Enterprise).
   - **Branch push restrictions and ruleset bypass lists require an org-owned repo** — a
     personal-account repo on Free cannot use either.
5. `curriculum/feature-glossary.md` covers the feature breadth named in the source discussion
   (Issues, Discussions, Projects, Milestones, PRs, Reviews, CODEOWNERS, Branch protection,
   Rulesets, Actions, Environments, Releases, Packages, Codespaces, Copilot, Apps, PATs/fine-grained
   tokens, Merge queue, CodeQL, Dependabot, secret scanning, Dependency review, SBOM, Webhooks,
   GraphQL/REST API, Audit log, EMU, SSO/SAML).
6. `curriculum/toolchain.md` lists every tool with an install command for Windows and states which
   lab uses it.
7. Every file under `docs/` carries a `produced-by` footer; every file under `curriculum/` carries
   the training banner.
8. The git history of `main` tells the story of the 12 labs in order, each as a merged PR.

---

## 17. Assumptions

- The learner is comfortable with TypeScript/Node at a "read and modify" level. The service is
  small enough that no deep TS knowledge is required, and every lab states the GitHub lesson
  independently of the code.
- The learner can create a second GitHub account (a second email is sufficient).
- Public repositories stay public. If the learner later makes the repo private, the free-plan
  feature set changes materially (Actions minutes become metered, CodeQL for private repos becomes
  an Advanced Security feature, environment protection rules become unavailable on Free) — this is
  noted in `enterprise-mapping.md`.
- No cloud provider account is needed.

---

## 18. Next steps

1. **User reviews this spec** and requests changes, if any.
2. Produce the implementation plan (`writing-plans`): a phased task list with explicit
   checkpoints, so the 12 labs are built and verified one at a time rather than in one big push.
3. Execute phase by phase, verifying `verify.sh` as each lab lands.
4. Confirm the outward-facing provisioning step (org creation, account creation, repo transfer)
   with the learner immediately before performing it.
