#!/usr/bin/env python3
"""Fetch a user's GitHub contributions with the GitHub CLI (`gh`).

Collects:
  - merged PRs authored by the user (title, body, size, labels, repo)
  - PRs reviewed by the user (excluding their own), with per-PR review states
  - issues authored by the user (RFCs, trackers, bug reports)

Writes three files to --out (default: data/github/):
  - contributions.json  full raw data, for precise lookups (e.g. PR bodies)
  - digest.md           compact, agent-readable summary with stats and
                        benchmark-looking lines extracted from PR bodies
  - stats.json          numbers the resume binds to with #stat("..."), so they refresh on every
                        fetch; the review window and focus area come from `meta.github_stats` in
                        the resume YAML (see AGENTS.md)

Requires: `gh` installed and logged in (`gh auth login`).

Usage:
  python3 scripts/fetch_github.py                      # everything, current gh user
  python3 scripts/fetch_github.py --since 2026-07-01   # only a time window
  python3 scripts/fetch_github.py --user someone --out /tmp/gh
"""

from __future__ import annotations

import argparse
import collections
import datetime as dt
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

PR_FIELDS = """
  ... on PullRequest {
    number title url body createdAt mergedAt state
    additions deletions changedFiles
    repository { nameWithOwner isPrivate }
    labels(first: 10) { nodes { name } }
  }
"""

REVIEWED_FIELDS = """
  ... on PullRequest {
    number title url createdAt mergedAt state
    author { login }
    repository { nameWithOwner isPrivate }
    labels(first: 10) { nodes { name } }
    reviews(author: "%(user)s", first: 50) {
      totalCount
      nodes { state submittedAt comments { totalCount } }
    }
  }
"""

ISSUE_FIELDS = """
  ... on Issue {
    number title url createdAt closedAt state
    repository { nameWithOwner isPrivate }
    comments { totalCount }
  }
"""

# Lines in PR bodies that look like measured results (numbers with %, x, ms, ...).
METRIC_RE = re.compile(
    r"([+\-−]?\d+(\.\d+)?\s*(%|×|x\b|ms\b|tok/s|tokens/s|s\b))|(\b(faster|speedup|throughput|latency|TTFT|TPOT|TPS|QPS|吞吐|延迟|加速|提升|降低)\b)",
    re.IGNORECASE,
)
NOISE_RE = re.compile(r"█|it/s|\[\s*\d+%\]|Completed \|")
TAG_RE = re.compile(r"\[([^\]]+)\]")


def gh(*args: str) -> str:
    try:
        return subprocess.run(
            ["gh", *args], check=True, capture_output=True, text=True
        ).stdout
    except FileNotFoundError:
        sys.exit("error: GitHub CLI `gh` not found. Install: https://cli.github.com/ then run `gh auth login`.")
    except subprocess.CalledProcessError as e:
        sys.exit(f"error: gh {' '.join(args[:2])} failed:\n{e.stderr}")


def current_user() -> str:
    return gh("api", "user", "--jq", ".login").strip()


def search(query: str, fields: str, type_: str = "ISSUE") -> list[dict]:
    """Run a paginated GraphQL search. GitHub caps each search at 1000 hits,
    so callers split long time ranges into yearly windows."""
    gql = """
    query($q: String!, $after: String) {
      search(query: $q, type: %s, first: 100, after: $after) {
        issueCount
        pageInfo { hasNextPage endCursor }
        nodes { %s }
      }
    }""" % (type_, fields)
    out, after = [], None
    while True:
        args = ["api", "graphql", "-f", f"query={gql}", "-f", f"q={query}"]
        if after:
            args += ["-f", f"after={after}"]
        data = json.loads(gh(*args))["data"]["search"]
        out += [n for n in data["nodes"] if n]
        if not data["pageInfo"]["hasNextPage"]:
            return out
        after = data["pageInfo"]["endCursor"]


def windows(since: dt.date, until: dt.date):
    """Yield (start, end) date windows of at most one year."""
    start = since
    while start <= until:
        end = min(dt.date(start.year, 12, 31), until)
        yield start, end
        start = end + dt.timedelta(days=1)


def search_windowed(base: str, date_field: str, fields: str, since, until) -> list[dict]:
    seen, out = set(), []
    for a, b in windows(since, until):
        for n in search(f"{base} {date_field}:{a}..{b}", fields):
            if n["url"] not in seen:
                seen.add(n["url"])
                out.append(n)
    return out


def metric_lines(body: str | None, limit: int = 4) -> list[str]:
    if not body:
        return []
    hits = []
    for line in body.splitlines():
        s = line.strip().strip("|").strip()
        if (8 <= len(s) <= 220 and METRIC_RE.search(s) and not NOISE_RE.search(s)
                and not s.startswith(("<!--", "```", "http"))):
            hits.append(re.sub(r"\s+", " ", s))
        if len(hits) >= limit:
            break
    return hits


def summarize(user: str, prs: list[dict], reviewed: list[dict], issues: list[dict], since, until) -> dict:
    by_repo = collections.Counter(p["repository"]["nameWithOwner"] for p in prs)
    by_org = collections.Counter(r.split("/")[0] for r in by_repo.elements())
    by_year = collections.Counter(p["mergedAt"][:4] for p in prs)
    tags = collections.Counter(t.strip() for p in prs for t in TAG_RE.findall(p["title"]))

    review_states = collections.Counter()
    inline_comments = 0
    for r in reviewed:
        for n in r["reviews"]["nodes"]:
            review_states[n["state"]] += 1
            inline_comments += n["comments"]["totalCount"]
    rev_by_repo = collections.Counter(r["repository"]["nameWithOwner"] for r in reviewed)
    rev_authors = {r["author"]["login"] for r in reviewed if r.get("author")}
    rev_merged = sum(1 for r in reviewed if r["mergedAt"])

    return {
        "user": user,
        "window": {"since": str(since), "until": str(until)},
        "generated_at": dt.datetime.now().isoformat(timespec="seconds"),
        "merged_prs": {
            "total": len(prs),
            "lines_added": sum(p["additions"] for p in prs),
            "lines_deleted": sum(p["deletions"] for p in prs),
            "by_org": dict(by_org.most_common()),
            "by_repo": dict(by_repo.most_common()),
            "by_year": dict(sorted(by_year.items())),
            "title_tags": dict(tags.most_common(25)),
        },
        "reviews": {
            "prs_reviewed": len(reviewed),
            "prs_reviewed_merged": rev_merged,
            "distinct_authors": len(rev_authors),
            "review_submissions": sum(review_states.values()),
            "by_state": dict(review_states),
            "inline_comments": inline_comments,
            "by_repo": dict(rev_by_repo.most_common()),
        },
        "issues": {
            "total": len(issues),
            "rfcs": sum(1 for i in issues if "rfc" in i["title"].lower()),
        },
    }


def write_digest(path: Path, stats: dict, prs: list[dict], reviewed: list[dict], issues: list[dict]) -> None:
    m, r = stats["merged_prs"], stats["reviews"]
    L = [
        f"# GitHub contributions digest: @{stats['user']}",
        "",
        f"- Window: {stats['window']['since']} .. {stats['window']['until']}  (generated {stats['generated_at']})",
        f"- Full data (PR bodies etc.): `contributions.json` next to this file",
        "",
        "## Stats",
        "",
        f"- Merged PRs: **{m['total']}** (+{m['lines_added']} / -{m['lines_deleted']} lines)",
        f"- By org: " + ", ".join(f"{k} {v}" for k, v in m["by_org"].items()),
        f"- By repo: " + ", ".join(f"{k} {v}" for k, v in m["by_repo"].items()),
        f"- By year: " + ", ".join(f"{k}: {v}" for k, v in m["by_year"].items()),
        f"- Title tags: " + ", ".join(f"[{k}] {v}" for k, v in m["title_tags"].items()),
        f"- PRs reviewed (others' PRs): **{r['prs_reviewed']}** ({r['prs_reviewed_merged']} merged, "
        f"{r['distinct_authors']} distinct authors); {r['review_submissions']} review submissions "
        f"({', '.join(f'{k} {v}' for k, v in r['by_state'].items())}); {r['inline_comments']} inline comments",
        f"- Reviews by repo: " + ", ".join(f"{k} {v}" for k, v in r["by_repo"].items()),
        f"- Issues authored: {stats['issues']['total']} (RFC-titled: {stats['issues']['rfcs']})",
        "",
        "## Issues / RFCs authored",
        "",
    ]
    for i in sorted(issues, key=lambda x: x["createdAt"], reverse=True):
        L.append(f"- {i['createdAt'][:10]} {i['repository']['nameWithOwner']}#{i['number']} [{i['state']}] {i['title']}")
    L += ["", "## Merged PRs (newest first)", ""]
    for p in sorted(prs, key=lambda x: x["mergedAt"], reverse=True):
        L.append(
            f"- {p['mergedAt'][:10]} {p['repository']['nameWithOwner']}#{p['number']} "
            f"(+{p['additions']}/-{p['deletions']}) {p['title']}"
        )
        for line in metric_lines(p.get("body")):
            L.append(f"    - > {line}")
    L += ["", "## Reviewed PRs (newest first)", ""]
    for x in sorted(reviewed, key=lambda x: x["createdAt"], reverse=True):
        states = collections.Counter(n["state"] for n in x["reviews"]["nodes"])
        author = (x.get("author") or {}).get("login", "?")
        status = "merged" if x["mergedAt"] else x["state"].lower()
        L.append(
            f"- {x['createdAt'][:10]} {x['repository']['nameWithOwner']}#{x['number']} by @{author} [{status}] "
            f"({', '.join(f'{k} {v}' for k, v in states.items())}) {x['title']}"
        )
    path.write_text("\n".join(L) + "\n", encoding="utf-8")


def load_stats_config(resume: Path) -> dict:
    """`meta.github_stats` from the resume YAML, e.g.
    {reviews_since: "2026-07-01", focus: {label: "AMD/ROCm", pattern: "rocm|amd|..."}}."""
    if not resume.exists():
        return {}
    import yaml  # only needed here; the fetch itself is stdlib-only
    cv = yaml.safe_load(resume.read_text(encoding="utf-8")) or {}
    return (cv.get("meta") or {}).get("github_stats") or {}


def resume_stats(cfg: dict, stats: dict, reviewed: list[dict], fetch_since: dt.date) -> dict:
    """Numbers the resume binds to (data/github/stats.json), addressed as #stat("a.b.c")."""
    m = stats["merged_prs"]
    out = {
        "generated_at": stats["generated_at"],
        "user": stats["user"],
        "merged_prs": {"total": m["total"], "by_org": m["by_org"], "by_repo": m["by_repo"]},
        "reviews": {k: stats["reviews"][k] for k in ("prs_reviewed", "prs_reviewed_merged", "distinct_authors")},
    }
    since = cfg.get("reviews_since")
    if not since:
        return out
    since = str(since)
    if since < str(fetch_since):
        print(f"warning: reviews_since {since} is before the fetch window ({fetch_since}); "
              "review numbers will be incomplete", file=sys.stderr)

    def window(prs: list[dict]) -> dict:
        return {
            "prs": len(prs),
            "merged": sum(1 for x in prs if x["mergedAt"]),
            "authors": len({x["author"]["login"] for x in prs if x.get("author")}),
            "submissions": sum(len(x["reviews"]["nodes"]) for x in prs),
        }

    # Reviews submitted on or after `since` (a PR counts once, however many times it was reviewed).
    win = []
    for x in reviewed:
        nodes = [n for n in x["reviews"]["nodes"] if (n["submittedAt"] or "")[:10] >= since]
        if nodes:
            win.append({**x, "reviews": {"nodes": nodes}})
    out["reviews_window"] = {"since": since, **window(win)}

    focus = cfg.get("focus") or {}
    if focus.get("pattern"):
        rx = re.compile(focus["pattern"], re.IGNORECASE)
        hits = [x for x in win
                if rx.search(x["title"]) or any(rx.search(l["name"]) for l in x.get("labels", {}).get("nodes", []))]
        out["reviews_window"]["focus"] = {"label": focus.get("label", ""), **window(hits)}
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--user", help="GitHub login (default: the logged-in gh user)")
    ap.add_argument("--since", help="YYYY-MM-DD (default: account creation date)")
    ap.add_argument("--until", help="YYYY-MM-DD (default: today)")
    ap.add_argument("--out", default=str(ROOT / "data" / "github"), help="output directory")
    ap.add_argument("--include-private", action="store_true", help="keep PRs from private repos")
    ap.add_argument("--resume", default=str(ROOT / "data" / "resume.zh.yaml"),
                    help="resume YAML whose meta.github_stats configures stats.json")
    args = ap.parse_args()

    user = args.user or current_user()
    until = dt.date.fromisoformat(args.until) if args.until else dt.date.today()
    if args.since:
        since = dt.date.fromisoformat(args.since)
    else:
        since = dt.date.fromisoformat(gh("api", f"users/{user}", "--jq", ".created_at").strip()[:10])

    print(f"fetching @{user} contributions {since}..{until}", file=sys.stderr)
    prs = search_windowed(f"author:{user} is:pr is:merged", "merged", PR_FIELDS, since, until)
    print(f"  merged PRs: {len(prs)}", file=sys.stderr)
    reviewed = search_windowed(
        f"reviewed-by:{user} -author:{user} is:pr", "created", REVIEWED_FIELDS % {"user": user}, since, until
    )
    # Search matches PRs reviewed at any time; keep only reviews submitted inside the window.
    for x in reviewed:
        x["reviews"]["nodes"] = [
            n for n in x["reviews"]["nodes"] if str(since) <= (n["submittedAt"] or "")[:10] <= str(until)
        ]
    reviewed = [x for x in reviewed if x["reviews"]["nodes"]]
    print(f"  reviewed PRs: {len(reviewed)}", file=sys.stderr)
    issues = search_windowed(f"author:{user} is:issue", "created", ISSUE_FIELDS, since, until)
    print(f"  issues: {len(issues)}", file=sys.stderr)

    if not args.include_private:
        prs = [p for p in prs if not p["repository"]["isPrivate"]]
        reviewed = [x for x in reviewed if not x["repository"]["isPrivate"]]
        issues = [i for i in issues if not i["repository"]["isPrivate"]]

    stats = summarize(user, prs, reviewed, issues, since, until)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    (out / "contributions.json").write_text(
        json.dumps({"stats": stats, "merged_prs": prs, "reviewed_prs": reviewed, "issues": issues},
                   ensure_ascii=False, indent=1),
        encoding="utf-8",
    )
    write_digest(out / "digest.md", stats, prs, reviewed, issues)
    bound = resume_stats(load_stats_config(Path(args.resume)), stats, reviewed, since)
    (out / "stats.json").write_text(json.dumps(bound, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(bound, ensure_ascii=False, indent=1))
    print(f"wrote {out/'contributions.json'}, {out/'digest.md'} and {out/'stats.json'}", file=sys.stderr)


if __name__ == "__main__":
    main()
