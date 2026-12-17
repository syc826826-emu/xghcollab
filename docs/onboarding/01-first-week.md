# Your first week at Northwind Trading

Welcome to the team. This guide covers how access works here, which
repositories exist, and how a change gets reviewed and merged.

## How to get access

Access is granted through GitHub **teams**, never by adding people directly to
repositories. A team is a named group of people inside the `syc826826-emu`
organization that receives repository permissions as a unit: when you join a
team you inherit everything the team can do, and when you leave, everything it
could do goes with you. Ask an organization owner to add you to the team that
matches your work — the grants are deliberate, per team, and auditable.

The organization has three teams, with deliberately asymmetric membership:

- **team-core** — core money logic; both the maintainer account and the
  teammate simulator account are members. It has `push` access to `xghcollab`.
- **team-platform** — platform and APIs; contains the maintainer account and
  has `push` access to `xghcollab`.
- **team-web** — web clients; contains the teammate simulator account and has
  `triage` access to `web-app`.

## Which repositories exist, and who owns each

Every repository below is owned by the `syc826826-emu` organization:

| Repository     | What it is                                      | Team access                                  |
| -------------- | ----------------------------------------------- | -------------------------------------------- |
| `xghcollab`    | The lab repository; holds `orders-api`          | `team-core` (push), `team-platform` (push)   |
| `platform-api` | Platform service where shared modules live      | No team grant yet                            |
| `shared-lib`   | Shared package repository                       | No team grant yet                            |
| `web-app`      | Web client that consumes the shared module      | `team-web` (triage only)                     |

Because the repositories belong to the organization rather than to a personal
account, team-based access, rulesets and CODEOWNERS all work as the labs expect.

## How to get a change reviewed

1. Open an issue describing the change, so the work is visible before it
   starts.
2. Create a short-lived branch from `main` (for example `feat/...` or
   `docs/...`), commit with a Conventional Commit message, and push the branch.
3. Open a pull request against `main`, fill in the pull request template, and
   link the issue. The CI workflow runs automatically on the pull request.
4. Request a review from a member of the owning team — for real money logic
   that means `team-core`. Both author and reviewer work in the same
   organization, so the teammate account can review your pull request and you
   can review theirs.
5. Address review threads, wait for the required checks to pass, then merge.

Keep changes small and reviewable. A pull request that touches one concern is
merged faster than one that touches five.

## What the least-privilege drill showed

In Lab 00 the teammate account (`Merlin-Song`) received permissions only
through teams — `push` on `xghcollab` through `team-core` and `triage` on
`web-app` through `team-web` — and we then attempted four actions as that
account without switching the active `gh` session. Pushing a new branch
(`lab/00-drill`) to `xghcollab` succeeded: `team-core`'s `push` access lets a
member push branches. Merging a pull request with `gh pr merge --admin` also
succeeded, which was the surprise — the teammate is not an administrator, but
`main` had no branch protection, ruleset or required check yet, so there was
nothing for `--admin` to bypass and ordinary write access was enough to merge.
Changing repository settings (`has_issues=false`) failed with `404 Not Found`:
write access cannot administer the repository. Creating a branch in `web-app`
also failed with `404 Not Found`: `triage` lets a team manage issues and pull
requests but cannot push commits or create refs. The lesson is that a
permission boundary only holds where a rule enforces it — which is why the
branch rules come next.

<!-- produced-by: Lab 00 — setup -->
