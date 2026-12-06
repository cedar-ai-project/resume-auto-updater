# Resume Auto Updater

English | [简体中文](README.zh-CN.md)

An **AI-powered, agent-native** resume updater for software engineers, especially those whose work
happens in open-source communities. Let a coding agent (Claude Code, Codex, Cursor, ...) turn your
merged PRs, code reviews, work reports and old resume into a quantified, up-to-date resume, then
render it to a polished PDF that always fits in **2 pages**.

## Features

- **GitHub sync**: pulls all your merged PRs, PR reviews and RFC issues with the GitHub CLI, extracts
  benchmark numbers from PR descriptions, and summarizes them into quantified achievements.
- **Reports → resume**: paste your weekly/monthly reports or self-review; the agent rewrites them as
  recruiter-facing bullets with measurable impact.
- **Import an old resume**: LaTeX / PDF / Word / Markdown in, structured YAML out, so you can keep
  iterating on it with this project's template.
- **2-page limit, automatically**: the build tries denser layouts first; if still too long, the agent
  shortens older experience and asks you before hiding low-impact items (nothing is deleted).
- **Chinese by default**, English on request.
- **PDF via [Typst](https://typst.app/)**: millisecond builds, good CJK typesetting, single binary.
  The look (serif fonts, navy accents, ruled section titles) follows the LaTeX
  [`resume`](https://github.com/liweitianux/resume) class by Weitian LI.

## Quick start

```bash
# 1. Install PyYAML, Typst and fonts (IBM Plex Serif/Mono, Noto Serif SC, Font Awesome) into ./fonts
bash scripts/setup.sh            # `bash scripts/setup.sh --check` only reports what is missing

# 2. Install and log in to the GitHub CLI (needed for GitHub sync)
#    https://cli.github.com/
gh auth login

# 3. Build the resume from data/resume.zh.yaml -> output/resume_zh_<date>.pdf
python3 scripts/build.py --preview
```

Requirements: Python 3.9+ with PyYAML, `curl`, `unzip`, and `gh` for GitHub sync.

## Using it with an agent

Open the project in your coding agent and just ask. The agent follows [`AGENTS.md`](AGENTS.md) and the
playbooks in [`skills/`](skills/):

| Say something like | What happens |
|---|---|
| "Pull my GitHub PRs and reviews and update my resume" | `scripts/fetch_github.py` → analysis → YAML update → PDF |
| "Here's my monthly report, add it to my resume" | report saved to `data/inputs/` → bullets merged → PDF |
| "Build a new resume from my old one: `old.pdf`" | old resume parsed into `data/resume.zh.yaml` → PDF |
| "Generate the English version" | `data/resume.en.yaml` translated → `build.py --lang en` |

## Install the skills

The playbooks in [`skills/`](skills/) are standard Agent Skills (`SKILL.md`), installable with the
[`skills`](https://github.com/vercel-labs/skills) CLI into Claude Code, Codex, Cursor and other agents:

```bash
# Install all skills of this project (interactive: pick agents and scope)
npx skills add cedar-ai-project/resume-auto-updater

# Install globally for Claude Code, no prompts
npx skills add cedar-ai-project/resume-auto-updater -a claude-code -g -y

# Install a single skill
npx skills add cedar-ai-project/resume-auto-updater --skill resume-github-sync
```

| Skill | Purpose |
|---|---|
| `resume-env-setup` | Prepare a new machine: check and install Python deps, Typst, fonts and the GitHub CLI. Other skills run its check first and call it automatically when something is missing |
| `resume-github-sync` | Pull merged PRs / reviews / RFCs from GitHub and turn them into quantified achievements |
| `resume-from-report` | Turn weekly / monthly reports and self-reviews into resume bullets |
| `resume-import` | Convert an old resume (LaTeX / PDF / Word / Markdown) into this project's YAML |
| `resume-build` | Render the PDF, keep it within 2 pages, generate the English version on request |

The skills drive the scripts in this repository, so they need a local checkout: when invoked outside
of one, the agent asks where it is or clones it. Inside this repository, Claude Code picks the skills
up automatically (`.claude/skills` links to `skills/`), no installation needed.

## Scripts

| Command | Purpose |
|---|---|
| `bash scripts/setup.sh [--check]` | Install PyYAML, Typst and fonts (idempotent); `--check` only reports status, exit 1 if something is missing |
| `python3 scripts/fetch_github.py [--since YYYY-MM-DD] [--user LOGIN]` | Fetch contributions to `data/github/` (`digest.md` + `contributions.json`) |
| `python3 scripts/build.py [--lang en] [--preview] [--max-pages N] [--density 0-6]` | Render PDF, auto-fit page limit; exits 2 if content must be trimmed |

## Project layout

```
data/resume.zh.yaml     your resume (source of truth); resume.en.yaml for English
data/photo.jpg          profile photo
data/inputs/            reports, old resumes, notes
data/github/            fetched GitHub data
template/resume.typ     Typst template
scripts/                setup, GitHub fetch, build
output/                 generated PDFs (output/preview/ for PNG previews)
skills/                 agent skills (.claude/skills -> skills)
```

## Resume data format

The resume is a YAML file (see [`data/resume.zh.yaml`](data/resume.zh.yaml)). Text fields accept
Typst markup: `*bold*`, `#n[+14.4%]` for highlighted metrics, `#gh("owner/repo#123")` for PR/issue
links, `#link("url")[text]`. Set `hidden: true` on any item to keep it in the data but not render it.
Escaping rules are in [`AGENTS.md`](AGENTS.md).

## Roadmap

See [`TODO.md`](TODO.md). Next up: multiple themes (colors and styles).

## License

The code and documentation are licensed under [Apache-2.0](LICENSE). Resumes you generate with the
tool are yours.

**Exception: personal data.** The owner's personal data in `data/`, `output/` and `references/`
(resume content, photo, contact details, generated PDFs) is **not** covered by Apache-2.0. All rights
reserved; see [`PERSONAL_DATA_NOTICE.md`](PERSONAL_DATA_NOTICE.md).

## Star History

[![Star History Chart](https://api.star-history.com/svg?repos=cedar-ai-project/resume-auto-updater&type=Timeline)](https://www.star-history.com/#cedar-ai-project/resume-auto-updater&Timeline)
