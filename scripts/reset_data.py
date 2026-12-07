#!/usr/bin/env python3
"""Remove the original author's personal resume data from a fork and start from a blank skeleton.

For people who forked or used this repository as a template: deletes the author's resume,
photo, GitHub data, inputs, generated PDFs and README sample screenshots, then copies
template/resume.example.zh.yaml to data/resume.zh.yaml. Code, template and docs are untouched.

Refuses to run when the current git/gh user is the original author, so the author cannot wipe
their own data by accident.

Usage:
  python3 scripts/reset_data.py --dry-run         # list what would change, change nothing
  python3 scripts/reset_data.py --yes             # do it
  python3 scripts/reset_data.py --yes --keep-samples   # keep docs/images/resume-sample-*.png
"""

from __future__ import annotations

import argparse
import datetime as dt
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUTHOR_LOGINS = {"shen-shanshan"}          # GitHub login / git user.name of the original author
SKELETON = ROOT / "template" / "resume.example.zh.yaml"


def run(*cmd: str) -> str:
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=20).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def current_identities() -> set[str]:
    ids = {run("git", "-C", str(ROOT), "config", "user.name")}
    if shutil.which("gh"):
        ids.add(run("gh", "api", "user", "--jq", ".login"))
    return {i for i in ids if i}


def targets(keep_samples: bool) -> list[Path]:
    data = ROOT / "data"
    paths = [
        *data.glob("resume.*.yaml"),
        *data.glob("photo.*"),
        *(data / "github").glob("*"),
        *[p for p in (data / "inputs").glob("*") if p.name != ".gitkeep"],
        *(ROOT / "output").glob("*"),
    ]
    if not keep_samples:
        paths += (ROOT / "docs" / "images").glob("resume-sample-*")
    return sorted(p for p in paths if p.exists())


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dry-run", action="store_true", help="only list what would change")
    ap.add_argument("--yes", action="store_true", help="confirm the deletion")
    ap.add_argument("--keep-samples", action="store_true", help="keep the README sample screenshots")
    args = ap.parse_args()

    who = current_identities()
    if who & AUTHOR_LOGINS:
        sys.exit(f"refusing: you are the original author ({', '.join(sorted(who & AUTHOR_LOGINS))}); "
                 "this script would delete your own resume data.")

    paths = targets(args.keep_samples)
    print("Will delete:" if not args.dry_run else "Would delete:")
    for p in paths:
        print(f"  {p.relative_to(ROOT)}{'/' if p.is_dir() else ''}")
    print(f"Will create: data/resume.zh.yaml (from {SKELETON.relative_to(ROOT)}), data/github/stats.json ({{}})")

    if args.dry_run:
        return
    if not args.yes:
        sys.exit("nothing changed: re-run with --yes to confirm (or --dry-run to preview).")

    for p in paths:
        shutil.rmtree(p) if p.is_dir() else p.unlink()
    (ROOT / "data" / "inputs").mkdir(parents=True, exist_ok=True)
    (ROOT / "data" / "inputs" / ".gitkeep").touch()
    (ROOT / "data" / "github").mkdir(parents=True, exist_ok=True)
    (ROOT / "data" / "github" / "stats.json").write_text("{}\n", encoding="utf-8")
    skeleton = SKELETON.read_text(encoding="utf-8").replace("YYYY-MM-DD", dt.date.today().isoformat())
    (ROOT / "data" / "resume.zh.yaml").write_text(skeleton, encoding="utf-8")
    print("done. Next: fill in data/resume.zh.yaml (or let the agent import your old resume / GitHub data).")


if __name__ == "__main__":
    main()
