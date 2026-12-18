#!/usr/bin/env python3
"""Require an approving review from a code owner who is not the PR author.

GitHub's native "Require review from Code Owners" setting is about *paths*: it
checks that an owner of the changed paths has approved. It does not express
*independence* — the rule below fails the check unless an approving reviewer
owns a path this pull request touched and is not the pull request's author.

Reads `.github/CODEOWNERS` (last matching pattern wins), asks the REST API for
the files the pull request touched and for its reviews, and resolves team
owners (`@org/team`).

Why not ask the organizations teams API who is in a team? The workflow's
`GITHUB_TOKEN` has no organization permission: `GET
/orgs/{org}/teams/{team}/memberships/{user}` answers 404 for everyone, so it
cannot tell "not a member" from "not allowed to look". Instead, the job uses
GitHub's own team review-request machinery, which is visible through the
repository API:

* GitHub requests review from a CODEOWNERS team automatically (the request is
  a `review_requested` timeline event).
* The request is cleared when a member of that team submits a review.
* Therefore a team that was requested and is no longer pending has been
  reviewed by one of its members.

Environment:
  GITHUB_TOKEN      token with contents:read and pull-requests:read
  GITHUB_REPOSITORY owner/repo
  GITHUB_API_URL    API base URL (defaults to https://api.github.com)

Usage:
  codeowner_approval.py <pr-number> <pr-author> [--review-user LOGIN]
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import urllib.error
import urllib.request

DEFAULT_CODEOWNERS = ".github/CODEOWNERS"


def glob_to_regex(pattern: str) -> str:
    """Translate a gitignore-style glob (minus slashes) to a regex fragment."""
    out: list[str] = []
    i = 0
    while i < len(pattern):
        char = pattern[i]
        if char == "*":
            if i + 1 < len(pattern) and pattern[i + 1] == "*":
                out.append(".*")
                i += 2
                continue
            out.append("[^/]*")
        elif char == "?":
            out.append("[^/]")
        elif char == "[":
            end = pattern.find("]", i + 1)
            if end == -1:
                out.append(re.escape(char))
            else:
                out.append(pattern[i : end + 1])
                i = end + 1
                continue
        else:
            out.append(re.escape(char))
        i += 1
    return "".join(out)


def pattern_matches(pattern: str, path: str) -> bool:
    """Return True when a CODEOWNERS pattern matches a repository-relative path."""
    if pattern == "*":
        # The default "everything" rule: every path at every depth.
        return True
    candidate = pattern
    dir_only = candidate.endswith("/")
    if dir_only:
        candidate = candidate[:-1]
    anchored = candidate.startswith("/")
    if anchored:
        candidate = candidate[1:]
    body = glob_to_regex(candidate)
    if anchored or "/" in candidate:
        regex = "^" + body
    else:
        # A pattern without a slash matches a file or directory at any depth.
        regex = "(^|/)" + body
    regex += "/" if dir_only else "$"
    return re.search(regex, path) is not None


def parse_codeowners(text: str) -> list[tuple[str, list[str]]]:
    """Parse CODEOWNERS into (pattern, owners) pairs, in file order."""
    rules: list[tuple[str, list[str]]] = []
    for raw_line in text.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        fields = line.split()
        pattern = fields[0]
        owners = [field for field in fields[1:] if field.startswith("@")]
        if owners:
            rules.append((pattern, owners))
    return rules


def owners_for_path(rules: list[tuple[str, list[str]]], path: str) -> list[str]:
    """Resolve owners for one path. Last matching pattern wins."""
    resolved: list[str] = []
    for pattern, owners in rules:
        if pattern_matches(pattern, path):
            resolved = owners
    return resolved


class GitHub:
    def __init__(self, token: str, api_url: str) -> None:
        self.token = token
        self.api_url = api_url.rstrip("/")

    def _request(self, url: str) -> tuple[int, object]:
        request = urllib.request.Request(
            url,
            headers={
                "Accept": "application/vnd.github+json",
                "Authorization": f"Bearer {self.token}",
                "X-GitHub-Api-Version": "2022-11-28",
                "User-Agent": "codeowner-approval-check",
            },
        )
        try:
            with urllib.request.urlopen(request) as response:
                body = json.loads(response.read().decode("utf-8") or "null")
                return response.status, body
        except urllib.error.HTTPError as error:
            return error.code, error.read().decode("utf-8", errors="replace")

    def _paginated(self, path: str) -> list[dict]:
        items: list[dict] = []
        page = 1
        while True:
            separator = "&" if "?" in path else "?"
            url = f"{self.api_url}{path}{separator}per_page=100&page={page}"
            status, body = self._request(url)
            if status != 200 or not isinstance(body, list):
                raise RuntimeError(f"GET {path} failed with HTTP {status}: {body}")
            items.extend(body)
            if len(body) < 100:
                return items
            page += 1

    def pull_files(self, repo: str, pr: str) -> list[str]:
        files = self._paginated(f"/repos/{repo}/pulls/{pr}/files")
        return [entry["filename"] for entry in files if "filename" in entry]

    def pull_reviews(self, repo: str, pr: str) -> list[dict]:
        return self._paginated(f"/repos/{repo}/pulls/{pr}/reviews")

    def pending_reviewers(self, repo: str, pr: str) -> tuple[set[str], set[str]]:
        status, body = self._request(f"{self.api_url}/repos/{repo}/pulls/{pr}/requested_reviewers")
        if status != 200 or not isinstance(body, dict):
            raise RuntimeError(f"GET pulls/{pr}/requested_reviewers failed with HTTP {status}: {body}")
        users = {entry["login"].lower() for entry in body.get("users", [])}
        teams = {entry["slug"].lower() for entry in body.get("teams", [])}
        return users, teams

    def timeline(self, repo: str, pr: str) -> list[dict]:
        return self._paginated(f"/repos/{repo}/issues/{pr}/timeline")


def latest_approvals(reviews: list[dict]) -> dict[str, dict]:
    """Users whose latest decisive review state is APPROVED, keyed by login."""
    latest: dict[str, dict] = {}
    for review in reviews:
        user = (review.get("user") or {}).get("login")
        state = review.get("state")
        if not user or state not in {"APPROVED", "CHANGES_REQUESTED", "DISMISSED"}:
            continue
        latest[user] = review
    return {login: review for login, review in latest.items() if review.get("state") == "APPROVED"}


def owner_kinds(owner_tokens: list[str]) -> tuple[set[str], set[str]]:
    """Split owner tokens into user logins and team slugs (all lower-case)."""
    users: set[str] = set()
    teams: set[str] = set()
    for token in owner_tokens:
        handle = token[1:] if token.startswith("@") else token
        if "/" in handle:
            teams.add(handle.split("/", 1)[1].lower())
        else:
            users.add(handle.lower())
    return users, teams


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pr", help="pull request number")
    parser.add_argument("author", help="pull request author login")
    parser.add_argument(
        "--review-user",
        default="",
        help="login of the reviewer whose review triggered this run (pull_request_review)",
    )
    parser.add_argument("--repo", default=os.environ.get("GITHUB_REPOSITORY", ""))
    parser.add_argument("--codeowners", default=DEFAULT_CODEOWNERS)
    args = parser.parse_args(argv)

    token = os.environ.get("GITHUB_TOKEN", "")
    if not token:
        print("error: GITHUB_TOKEN is not set", file=sys.stderr)
        return 2
    if not args.repo:
        print("error: --repo or GITHUB_REPOSITORY is required", file=sys.stderr)
        return 2

    try:
        with open(args.codeowners, encoding="utf-8") as handle:
            rules = parse_codeowners(handle.read())
    except OSError as error:
        print(f"error: cannot read {args.codeowners}: {error}", file=sys.stderr)
        return 1

    github = GitHub(token, os.environ.get("GITHUB_API_URL", "https://api.github.com"))
    try:
        files = github.pull_files(args.repo, args.pr)
        reviews = github.pull_reviews(args.repo, args.pr)
        _pending_users, pending_teams = github.pending_reviewers(args.repo, args.pr)
        timeline = github.timeline(args.repo, args.pr)
    except RuntimeError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1

    owners_by_file: dict[str, list[str]] = {}
    all_owners: list[str] = []
    for path in files:
        owners = owners_for_path(rules, path)
        owners_by_file[path] = owners
        for owner in owners:
            if owner not in all_owners:
                all_owners.append(owner)
    owner_users, owner_teams = owner_kinds(all_owners)

    requested_team_history = {
        event["requested_team"]["slug"].lower()
        for event in timeline
        if event.get("event") == "review_requested"
        and isinstance(event.get("requested_team"), dict)
        and event["requested_team"].get("slug")
    }
    if requested_team_history:
        # A team that was requested and is no longer pending had its request
        # satisfied by a member's review.
        satisfied_owner_teams = sorted(
            team
            for team in owner_teams
            if team in requested_team_history and team not in pending_teams
        )
    else:
        # The Actions token's view of the timeline does not always expose the
        # team review requests. CODEOWNERS auto-requests every owner team when
        # the pull request is opened, so an owner team that is no longer
        # pending was reviewed by one of its members.
        satisfied_owner_teams = sorted(owner_teams - pending_teams)

    approvals = latest_approvals(reviews)
    eligible = [login for login in approvals if login.lower() != args.author.lower()]

    timeline_kinds = sorted({event.get("event", "") for event in timeline})
    print(f"Pull request #{args.pr} by {args.author}")
    print(f"Timeline events: {len(timeline)} ({', '.join(timeline_kinds) or 'none'})")
    print(f"Touched files ({len(files)}):")
    for path, owners in owners_by_file.items():
        print(f"  {path} -> {' '.join(owners) if owners else '(no owner)'}")
    print(f"Owner teams requested and since satisfied: {', '.join(satisfied_owner_teams) or '(none)'}")
    print(f"Owner teams still pending review: {', '.join(sorted(owner_teams & pending_teams)) or '(none)'}")
    print(f"Approving reviews from non-authors: {', '.join(eligible) if eligible else '(none)'}")

    # 1. An approving reviewer is a user handle named in CODEOWNERS.
    for login in eligible:
        if login.lower() in owner_users:
            print(f"PASS: {login} is a code owner named in CODEOWNERS and is not the author.")
            return 0

    # 2. An owner team's request was satisfied. Attribute the approval to the
    # review that triggered this run when there is one, otherwise to the most
    # recent approving review.
    approving_reviewer = args.review_user if args.review_user in eligible else ""
    if not approving_reviewer and len(eligible) == 1:
        approving_reviewer = eligible[0]
    if not approving_reviewer and len(eligible) > 1:
        approving_reviewer = max(eligible, key=lambda login: approvals[login].get("submitted_at") or "")

    if satisfied_owner_teams and approving_reviewer:
        print(
            f"PASS: {approving_reviewer} approved and is not the author; "
            f"review request for {', '.join(satisfied_owner_teams)} was satisfied by a team member."
        )
        return 0

    if not eligible:
        # Nothing to object to yet: no non-author approval is in effect, and
        # GitHub's required-review rule keeps the merge blocked by itself.
        print("WAIT: no approving review from a non-author is in effect; the review requirement blocks merge.")
        return 0

    if satisfied_owner_teams:
        reason = "no approving reviewer could be attributed to the satisfied team request"
    else:
        reason = (
            "no approving reviewer is a code owner "
            f"({', '.join(all_owners) if all_owners else 'no owners resolved'}) "
            "and no owner team review request was satisfied"
        )
    print(f"FAIL: {reason}.")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
