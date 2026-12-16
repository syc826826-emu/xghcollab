> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Feature glossary

A breadth reference, not a tutorial. Each entry names what the feature is, who
uses it, the question it answers, and where — if anywhere — a lab exercises it.
For the plan-by-plan reality of what your environment has, see
[`enterprise-mapping.md`](enterprise-mapping.md).

### Issues

- **What it is:** A repository's unit of trackable work — a numbered item with a title, body, assignee, labels, milestone, state and a comment thread.
- **Who uses it:** Everyone on the team.
- **The question it answers:** What work exists, who owns it, and is it done?
- **Exercised in:** Lab 01, Lab 02, Lab 12.

### Issue types

- **What it is:** An organization-level classification of issues (such as Bug, Feature and Task, or custom types) that filters and boards can distinguish.
- **Who uses it:** Teams and organization administrators.
- **The question it answers:** What kind of work is this?
- **Exercised in:** Lab 02 explores the issue-field taxonomy; custom issue types are not exercised — see the enterprise mapping.

### Issue dependencies and sub-issues

- **What it is:** Links that make one issue a child of another (a sub-issue) or mark it as blocked by / blocking another (a dependency).
- **Who uses it:** Teams planning multi-step work.
- **The question it answers:** What has to happen before this can be finished?
- **Exercised in:** Not exercised — see the enterprise mapping.

### Labels

- **What it is:** Coloured, named tags attached to issues and pull requests for triage, filtering and automation.
- **Who uses it:** Everyone triaging or searching work.
- **The question it answers:** How do we categorise this work so we can find it later?
- **Exercised in:** Lab 01, Lab 02.

### Milestones

- **What it is:** A named, optionally due-dated bucket that groups issues and pull requests and shows a closed/total progress rollup.
- **Who uses it:** Product managers and release planners.
- **The question it answers:** What ships in this release, and how far along is it?
- **Exercised in:** Lab 02.

### Discussions

- **What it is:** A threaded, repository- or organization-scoped forum for open-ended conversation, separate from trackable tasks — no assignee, no due date, no close state.
- **Who uses it:** Anyone with a design question or an RFC.
- **The question it answers:** Where do we decide something that is not yet a task?
- **Exercised in:** Lab 02.

### Projects v2

- **What it is:** A flexible board, table or roadmap built on issues and pull requests, with custom fields, iterations, saved views and built-in automation workflows.
- **Who uses it:** Teams and delivery leads.
- **The question it answers:** Who is doing what, by when, across the team?
- **Exercised in:** Lab 03.

### Pull requests

- **What it is:** A proposal to merge one branch into another, carrying a diff, review thread, status checks and linked issues.
- **Who uses it:** Every contributor and reviewer.
- **The question it answers:** What is changing, why, and is it safe to merge?
- **Exercised in:** Lab 01, Lab 04, and every later lab.

### PR templates

- **What it is:** A Markdown checklist that pre-fills every new pull request description (with an optional template chooser).
- **Who uses it:** Contributors and reviewers.
- **The question it answers:** What must every change be asked about?
- **Exercised in:** Lab 01 (the file is seeded by the kit).

### Draft pull requests

- **What it is:** A pull request marked not ready for review — visible to the team, but not requesting reviewers and not mergeable while still a draft.
- **Who uses it:** Contributors sharing work in progress.
- **The question it answers:** How do we share unfinished work without asking for a review yet?
- **Exercised in:** Not exercised — see the enterprise mapping.

### Reviews and review threads

- **What it is:** Structured review states (comment, approve, request changes) and inline comment threads tied to lines of the diff.
- **Who uses it:** Reviewers and authors.
- **The question it answers:** Has someone with the right expertise approved this change?
- **Exercised in:** Lab 04.

### CODEOWNERS

- **What it is:** A committed file mapping paths to individuals or teams who are automatically requested — and optionally required — to review changes to those paths.
- **Who uses it:** Platform teams, repository administrators and contributors.
- **The question it answers:** Who owns this path, and who must approve it?
- **Exercised in:** Lab 07.

### Branch protection

- **What it is:** Per-branch rules — required reviews, status checks, push restrictions, admin enforcement — with only one protection rule per branch pattern.
- **Who uses it:** Repository administrators.
- **The question it answers:** What cannot happen to this branch?
- **Exercised in:** Lab 05, Lab 07.

### Rulesets

- **What it is:** The modern, layered replacement for branch protection: target branches or tags by pattern, aggregate rules most-restrictively, add bypass lists and commit-metadata rules, and tier enforcement without deleting anything.
- **Who uses it:** Repository and organization administrators.
- **The question it answers:** What policy applies here, to whom, and who may bypass it?
- **Exercised in:** Lab 05, Lab 09, Lab 12.

### GitHub Actions

- **What it is:** GitHub's CI/CD engine: YAML workflows triggered by events and run on GitHub-hosted or self-hosted runners.
- **Who uses it:** Contributors and platform maintainers.
- **The question it answers:** What must run automatically on every change?
- **Exercised in:** Lab 06, with extensions in Labs 07, 08 and 11.

### Environments and deployment protection rules

- **What it is:** Named deployment targets (for example `staging` and `production`) with protection gates such as required reviewers, wait timers and deployment branch policies.
- **Who uses it:** Release managers and on-call engineers.
- **The question it answers:** Who has to approve this deployment before it happens?
- **Exercised in:** Lab 08.

### Releases

- **What it is:** A versioned, annotated snapshot of a tag with release notes, assets and provenance, usable as a distribution point.
- **Who uses it:** Release managers and consumers of the software.
- **The question it answers:** What shipped, when, and what changed?
- **Exercised in:** Lab 08, Lab 09.

### Packages

- **What it is:** A per-organization or per-repository package registry (npm, container, Maven and more) for publishing and consuming shared artifacts.
- **Who uses it:** Teams that share libraries or services.
- **The question it answers:** Where does shared code live so other teams depend on it rather than copying it?
- **Exercised in:** Lab 10.

### Codespaces

- **What it is:** Cloud-hosted development environments provisioned from a devcontainer configuration.
- **Who uses it:** Developers and new joiners.
- **The question it answers:** How does a new joiner get the exact toolchain in minutes?
- **Exercised in:** Optional in Lab 00 (`curriculum/setup.md` §8); otherwise not exercised — see the enterprise mapping.

### Copilot

- **What it is:** GitHub's AI-assisted coding, chat and review features integrated into GitHub and the editor.
- **Who uses it:** Individual developers and teams.
- **The question it answers:** How do individuals and teams get AI assistance inside the workflow?
- **Exercised in:** Not exercised — see the enterprise mapping.

### GitHub Apps

- **What it is:** First-class integrations with their own identity, fine-grained permissions, optional webhook subscriptions and installation-scoped access.
- **Who uses it:** Platform integrators and administrators.
- **The question it answers:** How do we connect or automate a service without giving it a human's credentials?
- **Exercised in:** Not exercised — see the enterprise mapping.

### Personal access tokens (classic and fine-grained)

- **What it is:** Credentials that a user or script presents to the API — classic tokens carry broad scopes, fine-grained tokens are limited to selected repositories and permissions.
- **Who uses it:** Script authors and administrators.
- **The question it answers:** What credential does automation use, and how narrow can it be?
- **Exercised in:** Lab 00 (`gh auth refresh` and the `GH_TOKEN` pattern), Lab 12 (revoking the teammate's access).

### Merge queue

- **What it is:** A Team/Enterprise feature that re-tests queued pull requests against the latest base branch immediately before merging them.
- **Who uses it:** Teams merging frequently into a busy `main`.
- **The question it answers:** Is this pull request still green against what is actually on `main`?
- **Exercised in:** Lab 09 discusses it; it is not emulated — see the enterprise mapping.

### CodeQL

- **What it is:** GitHub's semantic code-analysis engine, run as an Action, which finds security and quality issues and uploads the results to code scanning.
- **Who uses it:** Security engineers and every contributor whose PR triggers the scan.
- **The question it answers:** Does our code contain a known vulnerability pattern?
- **Exercised in:** Lab 11.

### Dependabot

- **What it is:** Automated dependency alerts and scheduled version-update pull requests driven by `.github/dependabot.yml`.
- **Who uses it:** Maintainers and security teams.
- **The question it answers:** Are we running a component with a known advisory or an outdated version?
- **Exercised in:** Lab 11.

### Secret scanning and push protection

- **What it is:** Detection of credentials committed to a repository and, with push protection, rejection of a push that contains one before it lands.
- **Who uses it:** Every contributor and the security team.
- **The question it answers:** Did someone accidentally commit a secret, and can the platform stop it?
- **Exercised in:** Lab 11.

### Dependency review

- **What it is:** A pull-request check that flags dependency changes introducing vulnerable packages or disallowed licences.
- **Who uses it:** Reviewers and security teams.
- **The question it answers:** Does this pull request add a risky dependency?
- **Exercised in:** Not exercised — see the enterprise mapping.

### SBOM and artifact attestations

- **What it is:** Software Bills of Materials describing an artifact's dependencies, and cryptographically signed provenance statements tying an artifact to the build that produced it.
- **Who uses it:** Security and compliance teams during incident response.
- **The question it answers:** What exactly is in this artifact, and where did it come from?
- **Exercised in:** Lab 11 generates an SBOM with `syft`; attestations are not exercised — see the enterprise mapping.

### Webhooks

- **What it is:** HTTP callbacks sent on repository or organization events to an endpoint you control.
- **Who uses it:** Integrators and automation authors.
- **The question it answers:** How does another system react to events here in real time?
- **Exercised in:** Not exercised — see the enterprise mapping.

### REST and GraphQL APIs

- **What it is:** The two programmatic interfaces to GitHub — REST for resources and endpoints, GraphQL for typed, single-request queries over a graph.
- **Who uses it:** Every script, integration and `gh` command.
- **The question it answers:** How do we automate, audit and integrate GitHub itself?
- **Exercised in:** Lab 00, Lab 02 (Discussions via GraphQL), Lab 03 and Lab 12.

### Audit log

- **What it is:** An organization-level record of administrative and security-relevant events; the full queryable, streamable log is an Enterprise feature.
- **Who uses it:** Security, compliance and platform administrators.
- **The question it answers:** Who did what, when, and was any gate bypassed?
- **Exercised in:** Lab 12, emulated by `curriculum/scripts/audit-trail.sh`.

### Enterprise Managed Users

- **What it is:** Accounts owned and lifecycle-managed by an enterprise's identity provider rather than by the individuals using them.
- **Who uses it:** Enterprise IT and identity administrators.
- **The question it answers:** How do we guarantee access disappears when an employee leaves?
- **Exercised in:** Lab 12, emulated by the offboarding drill.

### SAML SSO

- **What it is:** Single sign-on with an external identity provider, alongside SCIM provisioning and IP allow lists on Enterprise.
- **Who uses it:** Enterprise IT administrators.
- **The question it answers:** How do we centralise authentication and access to the organization?
- **Exercised in:** Not exercised — documented in the enterprise mapping.

### Insights and repository analytics

- **What it is:** Charts and metrics on commits, pull requests, reviews, issues, traffic and dependency-graph activity.
- **Who uses it:** Engineering managers and maintainers.
- **The question it answers:** How healthy and active is this repository?
- **Exercised in:** Not exercised — see the enterprise mapping.

### Security advisories

- **What it is:** A private workflow for reporting, fixing and disclosing a vulnerability in a repository, backed by the global advisory database.
- **Who uses it:** Security researchers, maintainers and consumers.
- **The question it answers:** How do we handle a vulnerability report privately until a fix ships?
- **Exercised in:** Linked from the issue-template chooser in Lab 00; otherwise not exercised — see the enterprise mapping.

---

**For context only — GitLab, Bitbucket and Azure DevOps.** They solve the same
problems with different vocabulary: GitLab Merge Requests, Pipelines and Issues;
Bitbucket Pull Requests, Pipelines and Branch permissions; Azure DevOps Repos,
Boards, Pipelines and Branch Policies. Knowing which GitHub feature maps to
which is what makes a collaboration policy portable. None of them is exercised
by a lab.
