# Review policy

What "approved" means in this repository, and who can get around the gate.

## Who reviews what

Every change reaches `main` through a pull request. At least one approving
review from someone other than the author is required before merge. GitHub
refuses to let an author approve their own pull request, so the second seat —
the teammate simulator account — is what makes a review possible.

- **`team-core`** reviews changes to money logic (`src/domain/pricing.ts`,
  `src/domain/tax.ts`, `src/domain/discount.ts`) and the export use case.
- **`team-platform`** reviews tooling, workflows and infrastructure.
- **`team-web`** has only triage access to `web-app` and cannot approve or
  merge there.

Reviewers read the diff, leave inline comments on the exact line where a
concern sits, and request changes when the code is not ready.

## What "request changes" obliges the author to do

A `CHANGES_REQUESTED` review blocks the merge. The author must:

1. Reply in each thread — what was changed, or why it was not.
2. Push a commit that addresses the concern, with a test that fails without the
   fix where one is possible.
3. Re-request review once the threads are resolved.

The reviewer then reads the new commits and either approves or requests
changes again. The review state machine ends with an `APPROVED` review from
someone other than the author.

## Who may bypass the gate

- **Under a ruleset: nobody by default.** A ruleset applies to administrators
  too. The only exemptions are the actors named in the ruleset's
  `bypass_actors` list; until a team deliberately adds someone there, even an
  administrator's `gh pr merge --admin` is rejected.
- **Under classic branch protection** an administrator can merge with
  `gh pr merge --admin`, bypassing the required review. We confirmed this with
  a throwaway pull request: the admin merge succeeded while the approving
  review was missing. The bypass is recorded in the audit trail.

The admin escape hatch exists for emergencies (a broken build on `main`), not
as a review shortcut. Anyone who uses it is expected to say so in the pull
request afterwards.

<!-- produced-by: Lab 04 — code-review -->
