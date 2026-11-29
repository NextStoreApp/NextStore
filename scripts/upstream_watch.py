#!/usr/bin/env python3
"""Weekly digest of activity in repositories relevant to NextStore.

Reads public repository data through the GitHub API (via the `gh` CLI) and writes
a markdown digest to stdout. IMPORTANT: pull requests and issues are never rendered
as clickable links or `#123`-style references. A clickable link to someone else's
PR makes GitHub post a "mentioned" backlink into that PR's timeline, revealing both
the account and the watching activity. PRs are plain text plus the URL in backticks
(not autolinked). Commit and release links are safe: they have no mention timeline.
"""

import json
import subprocess
import sys
from datetime import datetime, timedelta, timezone

REPOS = [
    "SideStore/SideStore",
    "altstoreio/AltStore",
    "rileytestut/AltSign",
    "nab138/iloader",
    "nab138/isideload",
    "FrizzleM/SideInstaller",
    "jkcoxson/idevice",
    "jkcoxson/idevice_pair",
    "doronz88/pymobiledevice3",
    "claration/impactor",
    "jkcoxson/LocalDevVPN",
    "SideStore/StosVPN",
    "Dadoum/anisette-v3-server",
    "indygreg/apple-platform-rs",
]

KEYWORDS = [
    "fix", "bug", "sign-in", "signin", "pairing", "anisette", "crash",
    "install", "refresh", "2fa", "vpn", "jit",
]

DAYS = 7
MAX_COMMITS = 8
MAX_PRS = 5


def gh_api(endpoint):
    try:
        result = subprocess.run(
            ["gh", "api", endpoint],
            capture_output=True, text=True, timeout=30,
        )
        if result.returncode != 0:
            return None
        return json.loads(result.stdout)
    except Exception:
        return None


def matches_keywords(text):
    lowered = text.lower()
    return any(keyword in lowered for keyword in KEYWORDS)


def repo_section(repo, since_iso):
    lines = []
    commits = gh_api(f"repos/{repo}/commits?since={since_iso}&per_page={MAX_COMMITS}")
    if commits is None:
        print(f"warning: could not query {repo}", file=sys.stderr)
        return None

    if commits:
        lines.append("**Commits:**")
        for commit in commits:
            subject = commit["commit"]["message"].split("\n")[0][:90]
            sha = commit["sha"][:7]
            date = commit["commit"]["committer"]["date"][:10]
            url = f"https://github.com/{repo}/commit/{commit['sha']}"
            lines.append(f"- [`{sha}`]({url}) {subject} ({date})")

    releases = gh_api(f"repos/{repo}/releases?per_page=5")
    if releases:
        for release in releases:
            if release.get("published_at", "") >= since_iso:
                name = release.get("name") or ""
                lines.append(
                    f"- Release: [{release['tag_name']}]({release['html_url']}) — {name}"
                )

    pulls = gh_api(f"repos/{repo}/pulls?state=all&sort=updated&direction=desc&per_page=15")
    interesting = []
    if pulls:
        for pull in pulls:
            if pull["updated_at"] >= since_iso and matches_keywords(pull["title"]):
                state = "merged" if pull.get("merged_at") else pull["state"]
                # Safe format: no clickable link, no '#', URL inside backticks.
                interesting.append(
                    f"- **PR {pull['number']}** ({state}): {pull['title'][:80]}  \n"
                    f"  `{pull['html_url']}`"
                )
    if interesting:
        lines.append("**Interesting PRs:**")
        lines.extend(interesting[:MAX_PRS])

    if not lines:
        return None
    return f"### {repo}\n" + "\n".join(lines)


def main():
    since = datetime.now(timezone.utc) - timedelta(days=DAYS)
    since_iso = since.strftime("%Y-%m-%dT%H:%M:%SZ")

    sections = []
    for repo in REPOS:
        section = repo_section(repo, since_iso)
        if section:
            sections.append(section)

    if sections:
        print("\n\n".join(sections))
    else:
        print("_No matching activity this week._")

    print()
    print()
    print("---")
    print()
    watched = ", ".join(REPOS)
    print(
        f"<sub>Repos watched: {watched}. "
        "Repos not shown had no matching activity this week. "
        "PRs are filtered by keywords in the title (fix, sign-in, pairing, anisette, "
        "crash, install, refresh, 2fa, vpn, jit) and deliberately shown without "
        "clickable links: a link to someone else's PR makes GitHub post a 'mentioned' "
        "backlink into that PR.</sub>"
    )


if __name__ == "__main__":
    main()
