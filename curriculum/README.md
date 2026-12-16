> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# The GitHub Collaboration Curriculum

Twelve labs that teach enterprise GitHub collaboration by performing it, plus
a `00-setup` onboarding unit that provisions the environment. Roughly ten to
twelve hours in total, about an hour per lab.

> **The training material is an overlay.** A real enterprise repository would
> not contain the labs, hints, setup runbook or specs — delete those before
> your repository goes to production. That sentence is itself one of the
> lessons.

## How to use it

1. Read [`setup.md`](setup.md) and complete it. That is Lab 00, and it is a
   prerequisite for everything else.
2. Work the labs **in order**. Each one builds on the state the previous one
   left behind, and the final git history is meant to tell the story of all
   twelve.
3. Each lab ends with a **merged pull request** and a verification script that
   asserts the GitHub-side state actually changed.

| Lab                                  | Topic                           | Produces                                                                                      |
| ------------------------------------ | ------------------------------- | --------------------------------------------------------------------------------------------- |
| [00](labs/00-setup/)                 | Provision the environment       | Org, teams, repositories, teammate account                                                    |
| [01](labs/01-issue-to-pr/)           | Issue → branch → PR             | `src/application/exportReport.ts` extended with `exportOrderCsv`, `docs/api/orders-export.md` |
| [02](labs/02-triage-and-discuss/)    | Triage and discuss              | `docs/adr/ADR-0001-export-status-transport.md`                                                |
| [03](labs/03-iteration-board/)       | The iteration board             | A Projects v2 board with custom fields                                                        |
| [04](labs/04-code-review/)           | Code review, both sides         | Review threads, an approval, a recorded bypass                                                |
| [05](labs/05-branch-rules/)          | Make the rules real             | `.github/rulesets/main.json`, branch protection                                               |
| [06](labs/06-ci-gate/)               | CI as the gate                  | The full CI pipeline, required status checks                                                  |
| [07](labs/07-ownership-codeowners/)  | Ownership is code               | `.github/CODEOWNERS`, a `codeowner-approval` job                                              |
| [08](labs/08-release-environments/)  | Release, gated by a human       | Environments, deployment gates, a release                                                     |
| [09](labs/09-hotfix-path/)           | The hotfix path                 | `docs/runbooks/hotfix.md`, `docs/runbooks/rollback.md`                                        |
| [10](labs/10-innersource-reuse/)     | InnerSource: reuse across teams | A cross-repo PR, a shared package                                                             |
| [11](labs/11-supply-chain-security/) | Supply chain and secrets        | CodeQL, Dependabot, a blocked secret push                                                     |
| [12](labs/12-governance-drill/)      | Governance and the audit trail  | `scripts/audit-trail.sh`, an offboarding drill                                                |

## The three ideas everything serves

1. **Visibility** — who is working on what, where it went, where it is stuck.
   Answered by Issues, Projects and Discussions.
2. **Enforceability** — rules that hold under deadline pressure, because the
   platform applies them rather than a person remembering them. Answered by
   branch protection, rulesets, required status checks and CODEOWNERS.
3. **Traceability** — from requirement to code to review to deployment, one
   query. Answered by linked issues, recorded reviews, and an audit trail.

## Reference

- [`enterprise-mapping.md`](enterprise-mapping.md) — what GitHub Enterprise adds, and what this curriculum emulates
- [`feature-glossary.md`](feature-glossary.md) — the breadth of GitHub's collaboration features
- [`toolchain.md`](toolchain.md) — the tools, and which lab uses each
- [`specs/`](specs/) — the design spec this curriculum was built from
- [`plans/`](plans/) — the implementation plan
- [`ORDERS-API.md`](ORDERS-API.md) — the product README for `orders-api`

## Where to look when you are stuck

- Each lab has a `hints.md` with three escalating levels of nudge. Read one
  level, try again, read the next.
- `labs/verify-all.sh` runs every verification script in order and
  lists the labs that failed.
- `scripts/reset.sh` returns the environment to a clean slate if
  you want to restart a lab.
