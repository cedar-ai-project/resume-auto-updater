---
name: resume-build
description: Render the resume YAML to PDF with Typst, enforce the page limit (default 2 pages) by tightening layout and proposing content trims, and produce the English version on request. Use when the user asks to build, regenerate, preview, shorten, or translate the resume, e.g. "重新生成简历", "生成英文版简历", "build my resume PDF".
---

# Build the resume PDF

> **Project root.** All paths and commands below are relative to a checkout of
> [resume-auto-updater](https://github.com/cedar-ai-project/resume-auto-updater) (the directory that
> contains `scripts/build.py`). If this skill was installed elsewhere (e.g. via `npx skills add`) and the
> current directory is not such a checkout, ask the user where it is, or clone it with
> `git clone https://github.com/cedar-ai-project/resume-auto-updater` and `cd` into it first.

**Step 0 — environment.** Run `bash scripts/setup.sh --check` first. If it reports anything
`MISSING` (new machine, rebuilt container), follow the `resume-env-setup` skill
(`skills/resume-env-setup/SKILL.md`) to install it, then continue here.

## 1. Setup

Covered by Step 0 above (`resume-env-setup` installs Typst and the fonts).

## 2. Pick the language

- Default: Chinese, `data/resume.zh.yaml`.
- English only when the user explicitly asks: create/update `data/resume.en.yaml` by translating
  the Chinese file (set `meta.lang: en`, keep structure and numbers identical, use natural resume
  English — action verbs, past tense for past jobs, `end: present` stays as is). Then
  `python3 scripts/build.py --lang en`.

## 3. Build

```bash
python3 scripts/build.py --preview            # zh -> output/resume_zh_<YYYYMMDD>.pdf
python3 scripts/build.py --lang en --preview  # en
```

The script prints, per density tried, the page count and how full the last page is.

## 4. Check the result

Look at `output/preview/*.png`: overlapping text, awkward page breaks (a heading alone at the bottom
of a page), wrapped date lines, broken icons. Fix the template or wording as needed.

## 5. Page limit

Exit code 2 means the resume is still over the limit at the tightest density. Follow
"Keeping it within the page limit" in `AGENTS.md`: shorten older jobs first, then **ask the user**
which low-impact items to hide (`hidden: true`), never delete them.

Report the PDF path, page count, and last-page fill to the user.
