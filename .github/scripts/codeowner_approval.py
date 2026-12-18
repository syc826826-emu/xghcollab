#!/usr/bin/env python3
"""Require an approving review from a code owner who is not the PR author.

GitHub's native "Require review from Code Owners" setting is about *paths*: it
checks that someone who owns the changed paths has approved. It does not
express *independence* — the rule below fails the check unless at least one
approving reviewer is an owner of a path this pull request touched and is not
the pull request's author.

Reads the repository's `.github/CODEOWNERS` (last matching pattern wins),
asks the REST API for the files the pull request touched and for its reviews,
and resolves team owners (`@org/team`) through the organization teams API.

Environment:
  GITHUB_TOKEN      token with contents:read and pull-requests:read
  GITHUB_REPOSITORY owner/repo
  GITHUB_API_URL    API base URL (defaults to https://api.github.com)

Usage:
  codeowner_approval.py <pr-number> <pr-author> [--codeowners PATH]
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
        self._team_cache: dict[tuple[str, str, str], bool] = {}

    def _request(self, url: str) -> tuple[int, dict[str, str], object]:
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
                return response.status, dict(response.headers), body
        except urllib.error.HTTPError as error:
            body = error.read().decode("utf-8", errors="replace")
            try:
                parsed = json.loads(body)
            except json.JSONDecodeError:
                parsed = body
            return error.code, dict(error.headers), parsed

    def _paginated(self, path: str) -> list[dict]:
        items: list[dict] = []
        page = 1
        while True:
            separator = "&" if "?" in path else "?"
            url = f"{self.api_url}{path}{separator}per_page=100&page={page}"
            status, _headers, body = self._request(url)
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

    def is_team_member(self, org: str, team: str, login: str) -> bool:
        key = (org.lower(), team.lower(), login.lower())
        if key in self._team_cache:
            return self._team_cache[key]
        url = f"{self.api_url}/orgs/{org}/teams/{team}/memberships/{login}"
        status, _headers, body = self._request(url)
        if status == 200 and isinstance(body, dict):
            member = body.get("state") == "active"
        elif status == 404:
            member = False
        else:
            # 403 (the token cannot see organization teams) must not silently
            # pass or silently fail: we cannot tell, so the check errors out.
            raise RuntimeError(
                f"GET /orgs/{org}/teams/{team}/memberships/{login} failed with "
                f"HTTP {status}: {body}"
            )
        self._team_cache[key] = member
        return member


def latest_approvers(reviews: list[dict]) -> list[str]:
    """Users whose latest decisive review state is APPROVED."""
    latest_state: dict[str, str] = {}
    for review in reviews:
        user = (review.get("user") or {}).get("login")
        state = review.get("state")
        if not user or state not in {"APPROVED", "CHANGES_REQUESTED", "DISMISSED"}:
            continue
        latest_state[user] = state
    return [login for login, state in latest_state.items() if state == "APPROVED"]


def is_owner(github: GitHub, login: str, owner_tokens: list[str]) -> bool:
    for token in owner_tokens:
        handle = token[1:] if token.startswith("@") else token
        if "/" in handle:
            org, team = handle.split("/", 1)
            if github.is_team_member(org, team, login):
                return True
        elif handle.lower() == login.lower():
            return True
    return False


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pr", help="pull request number")
    parser.add_argument("author", help="pull request author login")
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

        owners_by_file: dict[str, list[str]] = {}
        all_owners: list[str] = []
        for path in files:
            owners = owners_for_path(rules, path)
            owners_by_file[path] = owners
            for owner in owners:
                if owner not in all_owners:
                    all_owners.append(owner)

        approvers = latest_approvers(reviews)
        eligible = [login for login in approvers if login.lower() != args.author.lower()]

        print(f"Pull request #{args.pr} by {args.author}")
        print(f"Touched files ({len(files)}):")
        for path, owners in owners_by_file.items():
            print(f"  {path} -> {' '.join(owners) if owners else '(no owner)'}")
        print(f"Approving reviews from non-authors: {', '.join(eligible) if eligible else '(none)'}")

        for login in eligible:
            if is_owner(github, login, all_owners):
                print(f"PASS: {login} is a code owner of a touched path and is not the author.")
                return 0
    except RuntimeError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1

    print(
        "FAIL: no approving review from a code owner of a touched path "
        f"({', '.join(all_owners) if all_owners else 'no owners resolved'}) other than the author."
    )
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
