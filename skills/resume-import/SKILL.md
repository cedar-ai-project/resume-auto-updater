---
name: resume-import
description: Extract work history from an existing resume (LaTeX, PDF, Word, Markdown, plain text) and rebuild it as this project's resume YAML so it can be maintained and rendered with the project template from then on. Use when the user provides an old resume, e.g. "从我的旧简历生成一份新简历", "import my old resume".
---

# Import an existing resume

> **Project root.** All paths and commands below are relative to a checkout of
> [resume-auto-updater](https://github.com/cedar-ai-project/resume-auto-updater) (the directory that
> contains `scripts/build.py`). If this skill was installed elsewhere (e.g. via `npx skills add`) and the
> current directory is not such a checkout, ask the user where it is, or clone it with
> `git clone https://github.com/cedar-ai-project/resume-auto-updater` and `cd` into it first.

**Step 0 — environment.** Run `bash scripts/setup.sh --check` first. If it reports anything
`MISSING` (new machine, rebuilt container), follow the `resume-env-setup` skill
(`skills/resume-env-setup/SKILL.md`) to install it, then continue here.

Follow the content rules in `AGENTS.md`.

## 1. Read the old resume

- `.tex` / `.md` / `.txt`: read directly. In LaTeX ignore the template (colors, macros, layout) and
  keep only content; commented-out lines (`% ...`) are usually items the user dropped — don't
  restore them unless asked, but mention them.
- `.pdf`: read with your file-reading tool. `.docx`: `pandoc -t markdown` if available.
- Keep the original under `data/inputs/` (or wherever the user put it) for reference.
- Photo: copy to `data/photo.jpg` and set `basics.photo`; if none, omit the field.

## 2. Map to the YAML schema

Use `data/resume.zh.yaml` as the schema reference:

- `basics`: name, `name_alt`, `headline` (role @ company | community role | focus), `contact_rows`
  (icons: phone, email, location, birthday, degree, github, linkedin, zhihu, blog, web).
- `summary`: one-paragraph personal summary (string).
- `highlights`: optional cards `{value, label}`; off by default (not listed in `layout.sections`).
- `experience[]`: `org`, `team`, `role`, `start`/`end` as `"YYYY.MM"` (`end: present` for the current
  job), optional one-line `summary`, and `projects[]` (`name`, `background`, `items`). Every job
  needs at least one project: the `experience` section renders each job as one compact line, the
  `project_experience` section renders the projects in detail (titled "org / team · project").
- `items[]`: either a plain string or `{tag, text, details[]}`.
- `projects[]`: personal projects `{name, url, stats, text}`.
- `skills[]`: `{label, text}`; `education[]`: `school, college, major, degree, start, end, note`.
- `layout.sections`: render order, default
  `[summary, education, experience, skills, project_experience, projects]`.
  `layout.experience_notes: false` hides the one-line job summaries in the compact list.

## 3. Improve while importing

- Rewrite bullets to the AGENTS.md pattern (tag + what you led + how + measured number).
- Keep all numbers from the original; flag bullets without numbers and ask the user for them.
- Apply recency weighting: older jobs shorter.
- If the user also has GitHub contributions or reports, offer to run `resume-github-sync` /
  `resume-from-report` next to bring it up to date.

## 4. Build and verify

`python3 scripts/build.py --preview`, inspect the PNGs, keep within the page limit.
