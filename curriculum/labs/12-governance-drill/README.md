> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 12 — Governance and the audit trail

**Scenario.** Audit time. Someone asks: *who changed `src/domain/pricing.ts` in
the last 90 days, who reviewed it, was any gate bypassed, and what was deployed
to production?* No spreadsheets. No Slack archaeology. You have an afternoon.

**Estimated time:** 75 minutes
**Prerequisites:** Lab 00–Lab 11

## What you will practise

- Reconstructing requirement → code → review → approval → deployment from the
  API with `curriculum/scripts/audit-trail.sh`.
- Answering an auditor's questions with data, not recollection.
- The **offboarding drill** — the manual stand-in for Enterprise Managed Users.
- The doc provenance audit: every `docs/` file names the lab that produced it.
- A one-page governance summary: how change is controlled, and who can
  override it.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 1. Extend the audit script

Extend `curriculum/scripts/audit-trail.sh` (seeded in the kit) so it answers
the audit questions from the API:

- Which PRs touched `src/domain/` in the last 90 days, and who approved each?
  (Ask the API for each PR's files:
  `gh api repos/$REPO_SLUG/pulls/<n>/files --jq '.[].filename'` and filter for
  `src/domain/`.)
- Which merges bypassed a rule, and who did it? (A bypass is visible as a merge
  performed with `--admin`: the API's `merged_by` field plus the absence of an
  approving review is the signal.)
- Which commits reached `main`, and which environment approval unblocked each
  production deployment?

Add a `--since` filter and a `--format json` mode. The seeded version covers
merged PRs, reviews, commits, deployments, workflow runs and rulesets; you are
adding path filtering and the bypass question.

### 2. Answer the audit questions

Paste the answers into `docs/adr/ADR-0002-release-governance.md` alongside the
governance model: which rulesets exist, who can bypass them, and what the
emergency path is. End it with:

```html
<!-- produced-by: Lab 12 — governance-drill -->
```

### 3. Offboarding drill — the EMU stand-in

The order matters: remove the teammate from the **teams first**, then from the
organization, prove the access is gone, and only then revoke the credential.

```bash
# 1. Capture a token for the teammate, so you can prove access is gone
#    AFTER you remove them but BEFORE you revoke the credential.
TEACH_TOKEN="$(gh auth token --user "$TEACHME")"

# 2. Teams first. Removing the organization membership first leaves the
#    team memberships dangling, and the next DELETE answers 404.
gh api --method DELETE "orgs/$ORG/teams/$TEAM_CORE/memberships/$TEACHME"
gh api --method DELETE "orgs/$ORG/teams/$TEAM_WEB/memberships/$TEACHME"

# 3. Then the organization membership.
gh api --method DELETE "orgs/$ORG/memberships/$TEACHME"

# 4. Prove the access is gone, using the captured token.
GH_TOKEN="$TEACH_TOKEN" gh api "repos/$REPO_SLUG" --jq .full_name 2>&1 | head -2

# 5. Now revoke the credential.
gh auth logout --user "$TEACHME"

# 6. Re-invite them — the labs need them for a re-run.
gh api --method PUT "orgs/$ORG/memberships/$TEACHME" --jq .state
```

Step 4 is the one that proves it: you cannot "try an action as them" once the
token is gone, so the credential has to outlive the removal — by exactly one
step.

Write `docs/runbooks/offboarding.md`: the checklist a real enterprise runs when
someone leaves. Note that on GHE with EMU this is *automatic* on IdP
deprovisioning; without EMU, "they still had access to three repositories" is
a real and common incident. End it with:

```html
<!-- produced-by: Lab 12 — governance-drill -->
```

### 4. Doc provenance audit

Run:

```bash
bash curriculum/scripts/check-docs.sh
```

Every file under `docs/` must carry a `<!-- produced-by: Lab NN — ... -->`
footer. Fix any that do not, by adding the footer — or, if a document
genuinely has no producing lab, move it out of `docs/`.

### 5. Write the governance summary

Write one page answering "how is change controlled in this repository, and who
can override it?". Save it as `docs/runbooks/governance-summary.md`, ending
with:

```html
<!-- produced-by: Lab 12 — governance-drill -->
```

## Success criteria

- `curriculum/scripts/audit-trail.sh` runs and its output contains the Lab 01
  PR and at least one bypass.
- `docs/adr/ADR-0002-release-governance.md`, `docs/runbooks/offboarding.md` and
  `docs/runbooks/governance-summary.md` exist with the
  `<!-- produced-by: Lab 12 — governance-drill -->` footer.
- `bash curriculum/scripts/check-docs.sh` reports zero problems.
- The teammate was removed from the organization and its teams, the access was
  proved gone, and then they were re-invited.

Check your work:

```bash
bash curriculum/labs/12-governance-drill/verify.sh
```

## What this solves

*Traceability.* Requirement → code → review → approval → deployment → release
is one query, not a week of archaeology.

## Enterprise reality

GHE adds the org audit log UI, SAML SSO, EMU and IP allow lists. Your script is
the hand-rolled equivalent — which is itself a lesson: enterprises buy the
platform feature to get this reliably.

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
