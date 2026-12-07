# AGENTS.md

Instructions for AI coding agents (Claude Code, Codex, Cursor, ...) working in this repository.
This project is **agent-native**: deterministic work (fetching GitHub data, rendering PDFs, checking
page count) lives in `scripts/`; analysis, summarization and trimming are done by you, the agent,
following the rules below.

## Repository rules

1. **README is bilingual, always update both.** `README.md` (English, default) and `README.zh-CN.md`
   (Chinese) must stay in sync. Any change to one README must be mirrored in the other in the same
   change set — same sections, same commands, same facts.
2. Track deferred work in `TODO.md`; tick items off there when done.
3. Scripts use the Python standard library plus PyYAML only. No other runtime deps.
4. After touching `template/` or `scripts/build.py`, rebuild the resume and look at the PNG previews
   (`--preview`) before claiming the change works.

## Layout

```
data/resume.zh.yaml      # the resume (Chinese, source of truth); resume.<lang>.yaml for other languages
data/photo.jpg           # profile photo referenced by basics.photo
data/inputs/             # reports / old resumes / notes the user hands over
data/github/digest.md    # output of scripts/fetch_github.py (contributions.json = full raw data)
data/github/stats.json   # numbers the resume binds to with #stat("..."); regenerated on every fetch
template/resume.typ      # Typst template (reads the YAML directly)
template/resume.example.zh.yaml  # blank resume skeleton for forks (copied by scripts/reset_data.py)
scripts/setup.sh         # installs PyYAML, Typst and fonts (IBM Plex, Noto Serif SC, Font Awesome); `--check` only reports
scripts/fetch_github.py  # gh CLI -> data/github/
scripts/build.py         # YAML -> PDF in output/, auto-fits the page limit
scripts/reset_data.py    # forks: remove the original author's data, start from the skeleton
skills/                  # agent skills (.claude/skills is a symlink to it)
```

## Workflows

| User intent | Playbook |
|---|---|
| New machine / "set up the resume tool" (also: any `setup.sh --check` failure) | `skills/resume-env-setup/SKILL.md` |
| "I forked this repo, replace the author's data with mine" | `skills/resume-fork-init/SKILL.md` |
| "Pull my GitHub PRs/reviews and update my resume" | `skills/resume-github-sync/SKILL.md` |
| "Here is my weekly/monthly report, add it to my resume" | `skills/resume-from-report/SKILL.md` |
| "Here is my old resume, build a new one from it" | `skills/resume-import/SKILL.md` |
| "Build / regenerate / translate my resume" | `skills/resume-build/SKILL.md` |

Every workflow starts with `bash scripts/setup.sh --check`; if anything is missing, run the
`resume-env-setup` playbook first (it installs Typst, fonts and PyYAML, and guides the GitHub CLI login).

Every workflow ends with a build: `python3 scripts/build.py` (add `--preview` and inspect the PNGs).

## Resume content rules

- **Language**: generate the **Chinese** resume (`data/resume.zh.yaml`) by default. Produce English
  (`data/resume.en.yaml`, `meta.lang: en`) only when the user explicitly asks; translate from the
  Chinese file so the two stay consistent.
- **Quantify results.** Every work-result bullet should carry a measured number (throughput +x%,
  latency −y%, N PRs reviewed, N× speedup, ...) wrapped in `#n[...]`. Take numbers only from sources
  (PR bodies, reports, old resume); never invent or estimate them. If a key item has no number, ask
  the user for one or leave it qualitative.
- **Structure of a bullet**: `tag` (Perf / Feature / Kernel / Bugfix / Community / AI ...) +
  `*what you led/built*` + how (technique) + measured impact + link to RFC/PR via `#gh("owner/repo#N")`.
- **Structure**: jobs are listed compactly under 工作经历 (`experience`), and their `projects` are
  detailed under 项目经历 (`project_experience`). Default section order follows the classic Chinese
  tech resume: summary → highlights → education → experience → skills → project experience →
  personal projects.
- **Item order in the current job's project**: `[Perf]` items first, one per model (e.g. DeepSeek-V4-Pro,
  DeepSeek-V4.1-Flash), each with numbered `details` (`<1>`, `<2>`, ...) per optimization; then the
  other tags (`[KV Cache]`, `[Kernel]`, `[Infra]`, `[Stability]`, ...); `[Community]` always last.
  New performance work for a model becomes a new detail under that model's `[Perf]` item.
- **Live GitHub numbers**: counts that come from GitHub (merged PRs, reviews, reviewed authors) are
  bound with `#stat("...")` to `data/github/stats.json`, never hard-coded, so every fetch + build
  refreshes them. The review window and the focus filter (e.g. AMD/ROCm by title/label regex) are
  configured in `meta.github_stats` of the resume YAML.
- **Recency weighting**: the current job gets the most detail (projects, sub-bullets); each older job
  gets progressively shorter; jobs older than ~5 years collapse to one or two lines.
- **Readability over density**: don't squeeze line spacing to fit more. The template's density
  presets keep leading ≥ 0.72em; if content still overflows, trim content instead.
- **Summary** (`summary`, top of the resume): one paragraph — current role, open-source roles
  (Maintainer / Core Contributor / Collaborator of named projects), headline contribution numbers
  (e.g. merged PRs), focus areas, way of working. Refresh the numbers from `data/github/digest.md`
  on every GitHub sync.
- **Highlights cards** (`highlights`) are supported by the template but off by default (not in
  `layout.sections`); the summary carries those facts as text. Only enable them if the user asks.
- **Personal projects** (`projects`): own repos worth showing, with stars (`stats: "★ N"`) fetched
  via `gh api repos/<owner>/<repo>`.
- Update `meta.updated` to today's date and `meta.sources` with what you used.

## Keeping it within the page limit (default 2 pages)

`scripts/build.py` first tries denser typesetting (density 0 → 6). If it still exits with code 2
(`OVER LIMIT`), trim content in this order, rebuilding after each step:

1. Shorten wording of older jobs; merge their sub-bullets into one line.
2. Remove `details` sub-bullets of older projects, keeping only the headline bullet.
3. Propose to the user a list of the lowest-impact items to hide (no number, small scope, superseded
   by newer work). **Ask before hiding**, then set `hidden: true` on them — never delete content, so
   it can be restored later.
4. Only as a last resort, shorten current-job bullets.

Also avoid the opposite: a resume that fills its pages looks better. If the last page is under
~85% full, enrich it — restore `hidden` items, add sub-bullets with measured results back to recent
work, or expand the summary/projects — then rebuild. The fill level is printed by `build.py`.

## Typst markup in YAML text fields

Text fields are evaluated as Typst markup. Use `>-` folded YAML scalars for long text (safe for `#`,
`:` and quotes). Available: `*bold*`, `#n[38.35%]` (highlighted metric), `#gh("vllm-project/vllm#52911")`
(linked `#52911`), `#link("https://...")[text]`, `#tag[Perf]`, `#stat("reviews_window.prs")` (a number
from `data/github/stats.json`; keys: `merged_prs.total`, `merged_prs.by_org.<org>`,
`merged_prs.by_repo.<owner/repo>`, `reviews.prs_reviewed`, `reviews_window.{prs,merged,authors}`,
`reviews_window.focus.{prs,merged,authors}`; an unknown key renders a red `?`).

Characters with special meaning — escape with a backslash when meant literally:
`#` → `\#`, `@` → `\@`, `$` → `\$`, `_` → `\_` (or wrap code identifiers in backticks: `` `max_tokens` ``),
`*` → `\*`, `<` before a word → `\<`. A text starting with `- `, `+ `, or `= ` becomes a list/heading.
The build fails loudly on markup errors; read the Typst error and fix the YAML line it points to.
