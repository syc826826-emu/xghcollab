# Offboarding runbook — removing someone's access

What to run when a teammate leaves or changes role. The order matters:
**teams first, then the organization, then prove the access is gone, and only
then revoke the credential.** Revoking early destroys the one credential that
can prove the removal worked; removing the organization membership before the
teams leaves team memberships dangling and the next `DELETE` answers 404.

## 1. Inventory the access

Access is spread across several systems, and none of them tells you about the
others. List all of it before removing anything:

- Organization membership and role:
  `gh api "orgs/$ORG/memberships/$TEACHME"`.
- Teams and their membership:
  `gh api "orgs/$ORG/teams?per_page=100"` and, for each team,
  `gh api "orgs/$ORG/teams/<team>/memberships/$TEACHME"`.
- Repository collaborator permission and effective permissions:
  `gh api "repos/$REPO_SLUG/collaborators/$TEACHME/permission"` and
  `gh api "repos/$REPO_SLUG" --jq .permissions` with their token.
- Ownership and override roles that outlive membership: `CODEOWNERS` teams,
  ruleset `bypass_actors`
  (`gh api "repos/$REPO_SLUG/rulesets/<id>" --jq .bypass_actors`), and
  environment required reviewers
  (`gh api "repos/$REPO_SLUG/environments"`). These must be reassigned, not
  just forgotten.
- Credentials: `gh auth status` for CLI accounts, personal access tokens,
  SSH and deploy keys, GitHub App installations, package tokens. Shared
  secrets the person could read are rotated, not merely removed.

## 2. Capture a credential for the proof

Before removing anything, keep one credential for the departing account so
step 4 can try it after the removal (in a shell variable only; never print or
commit it):

```bash
TEACH_TOKEN="$(gh auth token --user "$TEACHME")"
```

## 3. Remove the memberships — teams first

```bash
for team in team-core team-platform team-web; do
  gh api --method DELETE "orgs/$ORG/teams/$team/memberships/$TEACHME"
done
gh api --method DELETE "orgs/$ORG/memberships/$TEACHME"
```

Each `DELETE` answers `204 No Content`.

## 4. Prove the access is gone — with the captured token

Wait a few seconds: membership changes are eventually consistent and a check
run immediately after the `DELETE` can still answer `200`/`204` from a stale
view. Then, with the captured token:

```bash
GH_TOKEN="$TEACH_TOKEN" gh api -i "orgs/$ORG/memberships/$TEACHME"             # 404
GH_TOKEN="$TEACH_TOKEN" gh api -i "orgs/$ORG/members/$TEACHME"                 # 404
GH_TOKEN="$TEACH_TOKEN" gh api -i "orgs/$ORG/teams/team-core/memberships/$TEACHME"  # 404
GH_TOKEN="$TEACH_TOKEN" gh api "repos/$REPO_SLUG" --jq '.permissions.push'     # false
```

Do **not** use `GET repos/$REPO_SLUG` returning a name as the proof on a
public repository: anyone, token or not, can read it. The organization and
team endpoints and the `permissions` flags are the proof; a write probe
(`permissions.push`) is the next best thing to an action.

## 5. Revoke the credential

```bash
gh auth logout --user "$TEACHME"
```

This revokes the GitHub CLI OAuth token on GitHub and removes the local
credential; copies of the token stop working. Independently issued tokens
(PATs, SSH keys) have to be revoked at their source. If the logout reports
that revocation failed, the local credentials are kept so it can be retried.

## 6. Reassign, re-invite, record

- **Reassign** anything in step 1 that names the person: team ownership,
  ruleset bypass actor, environment required reviewer, CODEOWNERS entries,
  shared-secret rotation.
- **Re-invite only when the offboarding is temporary** (for example a
  simulator teammate needed for a re-run):
  `gh api --method PUT "orgs/$ORG/memberships/$TEACHME"` returns
  `state: pending`, and the pending user is not in `orgs/$ORG/members` until
  they accept. The invitee accepts as themselves with
  `gh api --method PATCH "user/memberships/orgs/$ORG" -f state=active`
  (accepted asynchronously: `202`, then `state: active`). Re-add the team
  memberships with
  `gh api --method PUT "orgs/$ORG/teams/<team>/memberships/$TEACHME" -f role=member`;
  it reports `active/member` once the organization membership is active.
- **Record** the timeline, the endpoints called and who approved the change.
  The merged offboarding pull request and the API history are the audit
  trail; `scripts/audit-trail.sh` can reconstruct it.

## EMU: the automatic version

On GitHub Enterprise Cloud with Enterprise Managed Users, people sign in
through the identity provider, not with personal accounts. Deprovisioning the
user in the IdP (SCIM) automatically suspends the EMU account, removes
organization and team access, and revokes credentials — the order above
happens for you. Without EMU, offboarding is this manual checklist, and the
common failure is exactly the one above: team membership, repository
collaborator grants, personal access tokens and environment reviewer roles
each live in a separate place, so a leaver quietly keeps access to
repositories and gates nobody remembered to check. The manual inventory in
step 1 is the stand-in for what EMU makes automatic.

## What we observed during the Lab 12 drill (2026-12-21)

- **Before:** `Merlin-Song` was an organization member (`role: member`), a
  member of `team-core`, `team-platform` and `team-web`, a repository
  collaborator with write access (`permissions` showed `push: true`,
  `triage: true`), the ruleset bypass actor and the `production` environment
  required reviewer.
- **Capture:** `TEACH_TOKEN="$(gh auth token --user Merlin-Song)"` (a 40-byte
  CLI OAuth token, kept in a shell variable).
- **Removal:** `DELETE` on teams `team-core`, `team-platform`, `team-web`
  → `204` each; `DELETE orgs/$ORG/memberships/Merlin-Song` → `204`.
- **Propagation:** immediately after the deletes the captured token still got
  `200 OK` from the org membership endpoint and `204` from the org member
  endpoint; seconds later the re-check showed `404` for the org membership,
  org member and all three team membership endpoints, and
  `permissions.push: false`. That stale window is why the checklist says to
  wait before trusting the probe.
- **The repo probe lied on a public repo:** with the token after removal,
  `gh api repos/$REPO_SLUG --jq .full_name` still answered
  `syc826826-emu/xghcollab` (public read), so the hint's one-liner proves
  nothing by itself; the org endpoints and `permissions.push` are the proof.
- **Revocation:** `gh auth logout --user Merlin-Song` printed
  `Revoked GitHub CLI OAuth token for Merlin-Song (github.com)` and
  `Logged out of github.com account Merlin-Song`. Re-authenticating as
  Merlin-Song made that account the active gh account; `gh auth switch
--user syc826826` put the maintainer back as active.
- **Re-invite:** `PUT orgs/$ORG/memberships/Merlin-Song` returned
  `state: pending`; the pending user did not appear in `orgs/$ORG/members`.
  Accepting as Merlin-Song with
  `PATCH user/memberships/orgs/$ORG -f state=active` returned `202 Accepted`
  and the next read showed `state: active`; re-adding the three teams gave
  `active/member` and repository `push` returned to `true`.

<!-- produced-by: Lab 12 — governance-drill -->
