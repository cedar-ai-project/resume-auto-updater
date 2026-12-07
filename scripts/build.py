#!/usr/bin/env python3
"""Render a resume YAML file to PDF with Typst, keeping it within the page limit.

Auto-fit: starts at the YAML's `layout.density` (default 0) and steps through
denser typesetting presets (0 = roomy ... 6 = tightest) until the resume fits
`meta.page_limit` (default 2) pages. If even the tightest preset overflows, the
PDF is still written but the script exits with code 2: content must be trimmed
(see AGENTS.md, "Keeping it within the page limit").

Usage:
  python3 scripts/build.py                  # Chinese resume: data/resume.zh.yaml
  python3 scripts/build.py --lang en        # English resume: data/resume.en.yaml
  python3 scripts/build.py --data path.yaml --out out.pdf
  python3 scripts/build.py --preview        # also write PNG page previews
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import shutil
import subprocess
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
TEMPLATE = ROOT / "template" / "resume.typ"
FONTS = ROOT / "fonts"
MAX_DENSITY = 6


def typst(*args: str) -> str:
    if not shutil.which("typst"):
        sys.exit("error: typst not found. Run: bash scripts/setup.sh")
    cmd = ["typst", *args, "--root", str(ROOT), "--font-path", str(FONTS), "--ignore-system-fonts"]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"error: typst failed:\n{r.stderr}")
    return r.stdout


def inputs(data_rel: str, density: int) -> list[str]:
    return ["--input", f"data={data_rel}", "--input", f"density={density}"]


def stats(data_rel: str, density: int) -> dict:
    out = typst("eval", "query(<resume-stats>).first().value", "--in", str(TEMPLATE), *inputs(data_rel, density))
    return json.loads(out)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--lang", default="zh", help="resume language; picks data/resume.<lang>.yaml (default: zh)")
    ap.add_argument("--data", help="explicit path to a resume YAML file (overrides --lang)")
    ap.add_argument("--out", help="output PDF path (default: output/resume_<lang>_<YYYYMMDD>.pdf)")
    ap.add_argument("--max-pages", type=int, help="override meta.page_limit")
    ap.add_argument("--density", type=int, choices=range(MAX_DENSITY + 1), help="force a density preset, no auto-fit")
    ap.add_argument("--preview", action="store_true", help="also render PNG previews to output/preview/")
    args = ap.parse_args()

    data = Path(args.data).resolve() if args.data else ROOT / "data" / f"resume.{args.lang}.yaml"
    if not data.exists():
        sys.exit(f"error: {data} not found")
    try:
        data_rel = "/" + data.relative_to(ROOT).as_posix()
    except ValueError:
        sys.exit(f"error: {data} must live inside the project ({ROOT}) so Typst can read it")

    # The template reads #stat(...) numbers from github/stats.json next to the YAML.
    stats_file = data.parent / "github" / "stats.json"
    if not stats_file.exists():
        stats_file.parent.mkdir(parents=True, exist_ok=True)
        stats_file.write_text("{}\n", encoding="utf-8")
        print(f"warning: {stats_file} missing; #stat(...) values render as '?'. "
              "Run scripts/fetch_github.py to fill it.", file=sys.stderr)

    cv = yaml.safe_load(data.read_text(encoding="utf-8"))
    meta, layout = cv.get("meta", {}), cv.get("layout", {})
    lang = meta.get("lang", args.lang)
    limit = args.max_pages or meta.get("page_limit", 2)

    if args.density is not None:
        candidates = [args.density]
    else:
        candidates = list(range(int(layout.get("density", 0)), MAX_DENSITY + 1))

    chosen, s = None, None
    for d in candidates:
        s = stats(data_rel, d)
        fill = s["end-y"] / s["page-height"]
        print(f"density {d}: {s['pages']} page(s), last page {fill:.0%} full", file=sys.stderr)
        if s["pages"] <= limit:
            chosen = d
            break
    density = chosen if chosen is not None else candidates[-1]

    out = Path(args.out) if args.out else ROOT / "output" / f"resume_{lang}_{dt.date.today():%Y%m%d}.pdf"
    out.parent.mkdir(parents=True, exist_ok=True)
    typst("compile", str(TEMPLATE), str(out), *inputs(data_rel, density))
    print(f"wrote {out} (density {density}, {s['pages']} page(s))")

    if args.preview:
        prev = ROOT / "output" / "preview"
        prev.mkdir(parents=True, exist_ok=True)
        for old in prev.glob(f"{out.stem}-*.png"):
            old.unlink()
        typst("compile", str(TEMPLATE), str(prev / f"{out.stem}-{{p}}.png"), "--ppi", "110", *inputs(data_rel, density))
        print(f"previews: {prev}/{out.stem}-*.png")

    if chosen is None:
        print(
            f"OVER LIMIT: {s['pages']} pages at the tightest density (limit {limit}). "
            "Trim content: shorten older experience first, then hide low-priority items (hidden: true).",
            file=sys.stderr,
        )
        sys.exit(2)


if __name__ == "__main__":
    main()
