> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Enterprise mapping

What GitHub Enterprise adds on top of what you have, feature by feature, and
what this curriculum does instead where Enterprise is required.

## How to read this

- **Available** — real, on your plan, exercised in a lab.
- **Emulated** — the real mechanism does not exist on your plan; the lab
  teaches a faithful stand-in and says so.
- **Documented** — Enterprise only. The lab explains the feature and the risk
  it addresses, and does not pretend to reproduce it.

## The matrix

| Capability                                                   | Status                            | Where                             |
| ------------------------------------------------------------ | --------------------------------- | --------------------------------- |
| Issues, issue types, sub-issues, dependencies                | Available                         | Lab 01, Lab 02                    |
| Discussions (repo and org)                                   | Available                         | Lab 02                            |
| Projects v2, custom fields, iterations, views                | Available                         | Lab 03                            |
| Milestones                                                   | Available                         | Lab 02                            |
| Pull Requests, templates, draft PRs                          | Available                         | Lab 01, Lab 04                    |
| Code review, inline comments, threads                        | Available                         | Lab 04                            |
| Branch protection                                            | Available                         | Lab 05                            |
| Rulesets (repo level)                                        | Available                         | Lab 05, Lab 09                    |
| Rulesets — commit-message rules                              | Available                         | Lab 05                            |
| Rulesets — bypass lists                                      | Available (org repo)              | Lab 05, Lab 09, Lab 12            |
| Rulesets — org-wide, many repos                              | **Emulated**                      | Lab 05, Lab 12                    |
| Restrict who can push                                        | Available (Free org, public repo) | Lab 05                            |
| Require review from code owners                              | Available (public repo)           | Lab 07                            |
| Merge queue                                                  | **Documented**                    | Lab 09                            |
| Actions, environments, required reviewers                    | Available (public repo)           | Lab 06, Lab 08                    |
| Releases, Packages                                           | Available                         | Lab 08, Lab 10                    |
| CODEOWNERS                                                   | Available                         | Lab 07                            |
| Dependabot, CodeQL, secret push protection                   | Available (public repo)           | Lab 11                            |
| Actions OIDC                                                 | Available                         | Lab 08                            |
| Org audit log                                                | **Emulated**                      | Lab 12                            |
| Enterprise Managed Users                                     | **Emulated**                      | Lab 12                            |
| SAML SSO, SCIM, IP allow list                                | **Documented**                    | —                                 |
| Internal repositories                                        | **Documented**                    | Lab 10                            |
| Merge conflict / stale-approval / multiple-approver variants | varies                            | Edge cases inside Labs 04, 05, 09 |

## Sources consulted for this baseline

- `https://docs.github.com/en/get-started/learning-about-github/githubs-plans`
  — per-plan feature lists.
- `https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches`
  — "Protected branches are available in public repositories with GitHub Free and
  GitHub Free for organizations"; "Actors may only be added to bypass lists when
  the repository belongs to an organization"; "You can enable branch
  restrictions in public repositories owned by a GitHub Free organization…"
- `https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets`
  — "Rulesets are available in public repositories with GitHub Free and GitHub
  Free for organizations"; "A ruleset… applies to a repository **or to multiple
  repositories in an organization for customers on GitHub Team and GitHub
  Enterprise plans**"; and the aggregation rule: _"If the same rule is defined
  in different ways across the aggregated rulesets, the most restrictive version
  of the rule applies."_
- `https://docs.github.com/en/get-started/learning-about-github/githubs-plans`
  — "120 GitHub Codespaces core hours per month", "500 MB GitHub Packages
  storage", "Deployment protection rules for public repositories", "Team access
  controls for managing groups" (Free for organizations).

## Corrections found during design

These three are the ones most likely to be reintroduced by accident, so they
are written down rather than left implicit in the matrix:

1. **Org-wide rulesets are Team/Enterprise**, not available on a Free org. A
   Free organization applies rulesets per repository only.
2. **Required code-owner review is available on public repos on Free** — it is
   not a Team/Enterprise-only feature. (The _ruleset_ rule
   `pull_request.require_code_owner_review` is the paid variant; the
   branch-protection sub-setting is Free on public repositories.)
3. **Branch push restrictions and ruleset bypass lists require an org-owned repository.** A personal-account repository on the Free plan cannot use
   either, which is why Lab 00 transfers this one into an organization.

## If you make the repository private

The baseline above assumes a **public** repository, and the curriculum is built
on that. Making it private changes the free-plan feature set materially:
Actions minutes become metered, CodeQL for private repositories is not
available on the Free plan, and secret scanning is not enabled by default. If
you switch, re-run the probe and correct the rows that disagree — that is what
the "Your environment's actual results" section below is for.

## Enterprise-only capabilities in detail

### Org-wide rulesets — emulated

An organization-level ruleset applies one policy to every repository in the
organization and, on Enterprise, can be _required_ so individual repositories
cannot opt out. It is not available on the Free organization plan.

**How the curriculum teaches it.** Lab 05 has you try to create one and read
the API's refusal. Then it shows the pattern the Enterprise feature automates:
one ruleset JSON file, applied to every repository by a script. That script is
exactly what an organization without org-level rulesets runs, and it is what
you would write anyway so that the policy lives in version control.

### Org audit log — emulated

The Enterprise audit log is a queryable record of every administrative action
across the organization, streamed to a SIEM.

**How the curriculum teaches it.** `scripts/audit-trail.sh`
reconstructs the same answers from the public API: which PRs touched a path,
who reviewed them, which merges bypassed a rule, which commits reached
production and which approval unblocked each deployment.

### Enterprise Managed Users — emulated

EMU ties the lifecycle of a GitHub account to the identity provider. When
someone leaves the company, access ends automatically.

**How the curriculum teaches it.** Lab 12 runs the manual version for real:
remove the teammate from the organization and its teams, revoke their token,
prove the access is gone, and write the checklist you would run. The lesson
is that the manual process is the one that gets skipped — which is exactly
why enterprises buy EMU.

### Merge queue — documented

A merge queue re-tests each pull request against the current state of the
target branch before merging it, so a PR cannot be green when it was opened
and red when it lands.

**Why it matters.** It fixes a class of bug that no amount of status checking
fixes: `main` moving underneath an approved PR.

**Why the curriculum does not emulate it.** It cannot be emulated faithfully;
a local rebase-and-retest is a different mechanism with different guarantees.
Lab 09 teaches it as the modern answer and asks what it would and would not
have solved.

### SAML SSO, SCIM, IP allow list — documented

Identity and network controls rather than collaboration mechanics. Documented
with the risk each addresses; not reproduced.

## Your environment's actual results

Probe run on 2026-12-17 against `syc826826-emu/xghcollab` (learner tier):

```
CAPABILITY                           VERDICT          VALUE
--------------------------------------------------------------------------------
rulesets API (repo level)            AVAILABLE        reachable
branch protection                    AVAILABLE        reachable, not configured (HTTP 404)
environments (repo level)            AVAILABLE        reachable
actions enabled                      AVAILABLE        true
secret push protection enabled       BLOCKED          disabled
code scanning enabled                BLOCKED          (no value reported)
discussions enabled                  AVAILABLE        true
required code-owner review           AVAILABLE        reachable, not configured (HTTP 404)
branch push restrictions             AVAILABLE        reachable, not configured (HTTP 404)
ruleset bypass lists                 AVAILABLE        reachable (0)
teams                                AVAILABLE        reachable
org-wide rulesets                    ENTERPRISE-ONLY  paid plan required (HTTP 403)
org audit log                        ENTERPRISE-ONLY  paid plan required (HTTP 404)
projects (needs read:project scope)  AVAILABLE        reachable
```

### Disagreements with the matrix

- **secret push protection enabled — BLOCKED (disabled).** The matrix lists
  secret scanning and push protection as available on Free public repositories,
  but they are not enabled on this repository yet. This is a setting, not a
  plan gate; Lab 11 turns it on.
- **code scanning enabled — BLOCKED (no value reported).** CodeQL code scanning
  is available on Free public repositories, but no code-scanning configuration
  exists yet, so the API reports no status. Lab 11 adds the workflow.
- Every other row agrees with §8: org-wide rulesets and the org audit log are
  Enterprise-only, as predicted, and the three repo-level capabilities
  "verified empirically" in Lab 00 (required code-owner review, branch push
  restrictions, ruleset bypass lists) all answer on this org-owned public
  repository.
