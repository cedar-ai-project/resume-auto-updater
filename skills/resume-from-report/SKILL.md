---
name: resume-from-report
description: Turn work reports written for a manager (weekly/monthly/quarterly reports, self-reviews, OKR summaries) into quantified resume achievements and merge them into the resume YAML, then rebuild the PDF. Use when the user pastes or drops a report, e.g. "这是我的周报/月报，帮我整理到简历里", "add this monthly report to my resume".
---

# Turn work reports into resume content

> **Project root.** All paths and commands below are relative to a checkout of
> [resume-auto-updater](https://github.com/cedar-ai-project/resume-auto-updater) (the directory that
> contains `scripts/build.py`). If this skill was installed elsewhere (e.g. via `npx skills add`) and the
> current directory is not such a checkout, ask the user where it is, or clone it with
> `git clone https://github.com/cedar-ai-project/resume-auto-updater` and `cd` into it first.

**Step 0 — environment.** Run `bash scripts/setup.sh --check` first. If it reports anything
`MISSING` (new machine, rebuilt container), follow the `resume-env-setup` skill
(`skills/resume-env-setup/SKILL.md`) to install it, then continue here.

Follow the content rules in `AGENTS.md`.

## 1. Collect the input

- Pasted text: save it to `data/inputs/<YYYY-MM-DD>-<kind>.md` so later updates can re-read it.
- Files: accept Markdown/text directly; read PDFs with your file-reading tool; for `.docx` use
  `pandoc -t markdown` if available, otherwise ask the user to paste the text.

## 2. Extract

Reports are written for a manager, a resume is written for a recruiter. For each piece of work pull:

- **Outcome + number** (perf gain, cost saved, users/customers, incidents resolved, PRs reviewed).
- **Your role**: led / designed / implemented / coordinated N people.
- **Method**: the technique that produced the outcome (one short phrase).
- **Evidence links**: RFCs, PRs, public benchmarks.

Drop: process chatter, plans not yet done ("下周计划"), internal-only acronyms (rewrite them as
industry terms), and anything confidential (customer names, unreleased products, internal numbers
the user marks as private — ask if unsure).

Weekly reports: aggregate across weeks into themes, report the final number, not each week's.

## 3. Merge

- Map each theme to the right job/project in `data/resume.zh.yaml`; update existing bullets
  (refresh numbers) instead of adding near-duplicates.
- In-progress work: one short line at most ("推进中"/"WIP"), or leave out until it has results.
- If numbers conflict with GitHub data or older bullets, prefer the newer measured source and tell
  the user about the conflict.

## 4. Build and verify

`python3 scripts/build.py --preview`, inspect the PNGs, keep within the page limit (AGENTS.md).
Summarize for the user which report items became which bullets and which were skipped and why.
