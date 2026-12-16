> 🧪 Training artifact — part of the xghcollab curriculum, not part of the orders-api product.

# Lab 08 — Release, gated by a human

**Scenario.** Merging to `main` should ship to staging automatically. Production
must never ship without a human saying yes.

**Estimated time:** 75 minutes
**Prerequisites:** Lab 05

## What you will practise

- A release workflow: build → test → package → deploy — with **staging**
  automatic and **production** behind an environment gate.
- Environments and deployment protection rules: required reviewers, branch
  policies, deployment history.
- Approving — and rejecting — a pending production deployment.
- Publishing a GitHub Release with generated notes.
- Planting the hardcoded secret that Lab 11 will catch at push time.

## Tasks

Source the environment file in each new terminal:

```bash
source curriculum/scripts/env.sh
```

### 1. Write `.github/workflows/release.yml`

Build → test → package → deploy to **staging** automatically; deploy to
**production** behind an environment gate. The "deploy" is publishing a tarball
as an artifact and recording a deployment — no cloud account is required, and
none is needed to learn the mechanism.

### 2. Create the environments

```bash
gh api --method PUT "repos/$REPO_SLUG/environments/staging" \
  --input .github/environments/staging.json
gh api --method PUT "repos/$REPO_SLUG/environments/production" \
  --input .github/environments/production.json
```

Generate `.github/environments/production.json` with `jq`, so the reviewer id
is resolved rather than typed by hand:

```bash
TEACHME_ID="$(gh api "users/${TEACHME}" --jq .id)"
jq -n --argjson id "$TEACHME_ID" '{
  wait_timer: 0,
  prevent_self_review: false,
  reviewers: [{ type: "User", id: $id }],
  deployment_branch_policy: {
    protected_branches: false,
    custom_branch_policies: true
  }
}' > .github/environments/production.json
```

The resulting file is:

```json
{
  "wait_timer": 0,
  "prevent_self_review": false,
  "reviewers": [{ "type": "User", "id": 12345678 }],
  "deployment_branch_policy": {
    "protected_branches": false,
    "custom_branch_policies": true
  }
}
```

(The `id` above is an example shape — the real value comes from the `jq`
command.) Environment protection rules are available for **public**
repositories on the Free plan — this is the one enterprise gate you can
actually pull the lever on for free.

The branch policy itself is a **separate endpoint**. `deployment_branch_policy`
is an object of two booleans; the *names* are created by:

```bash
gh api --method POST "repos/$REPO_SLUG/environments/production/deployment-branch-policies" \
  -f name=main -f type=branch
```

and read back with:

```bash
gh api "repos/$REPO_SLUG/environments/production/deployment-branch-policies" \
  --jq '.branch_policies[].name'
```

### 3. Deploy to staging

Watch the deployment appear in the environment's deployment history
(`gh api repos/$REPO_SLUG/deployments`). The deploy job must carry
`environment: staging` — only a job with an `environment:` key produces a
deployment object at all.

### 4. Trigger the production deployment

**The workflow pauses**, waiting for a reviewer. Observe the pending deployment,
then approve it as the teammate. Watch it complete.

### 5. Trigger it by accident

Start a production deploy without intending to, observe it sitting in "waiting
for approval", then **reject** it. This is the "no accidental release" lesson,
experienced rather than described.

### 6. Publish a GitHub Release

```bash
gh release create v0.1.0 --generate-notes --title "v0.1.0" --repo "$REPO_SLUG"
```

### 7. Plant the flaw

On a **scratch branch — not `main`** — add a hardcoded credential to the config
fallback in `src/infra/config.ts`:

```bash
git switch -c lab/08-plant-secret
```

```ts
// Legacy fallback — still referenced by the billing job.
const LEGACY_API_KEY = 'sk_live_<REPLACE_WITH_32_RANDOM_CHARACTERS>';
```

Replace the placeholder with **32 random letters and digits**, typed as **one
continuous string literal** — for example `TESTONLY` followed by 23 digits
(9 + 23 = 32), so it is obviously fake to a human reader.

Two details that matter:

- **Type it yourself. Do not copy a value from this document.** This document
  is committed to a repository with secret-scanning push protection enabled. A
  literal credential-shaped string here would block the kit's own push.
- **One literal, no concatenation.** Push protection matches the raw text of
  the commit, so `'sk_live_' + 'abc…'` would *not* be caught and the lab would
  demonstrate nothing. Write it as a single string.

Commit it, but **do not push it yet** — Lab 11 handles that. `main` must stay
clean: an unpushed secret commit is still an ancestor of `main`, so every later
push that carries it is blocked by push protection — including Lab 09's hotfix
branch and Lab 10's push. The learner would hit a "secret detected" block in
Lab 09, before the lab where it is the lesson.

### 8. Produce the artifact

Write `docs/runbooks/release.md` — the release runbook a 2am on-call person
follows. End it with:

```html
<!-- produced-by: Lab 08 — release-environments -->
```

## Success criteria

- The `staging` and `production` environments exist.
- `production` has a protection rule with at least one required reviewer and a
  deployment branch policy.
- At least one deployment to `production` succeeded.
- A GitHub Release exists.
- `docs/runbooks/release.md` exists with a
  `<!-- produced-by: Lab 08 — release-environments -->` footer.

Check your work:

```bash
bash curriculum/labs/08-release-environments/verify.sh
```

## What this solves

*Enforceability* at the deployment boundary. "Don't release without approval"
becomes a platform gate, and the release process is documented in code and in
a runbook rather than in one person's memory.

## Enterprise reality

GHE adds deployment branch policies, custom deployment protection rules driven
by apps, and audit-log integration answering "who approved the production
deploy at 3am".

## Resume point

Before you begin, record the commit SHA of `main`:

```bash
git rev-parse HEAD
```

If you want to redo this lab from the start, run `git reset --hard <that-sha>`.
