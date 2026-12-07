---
name: resume-github-sync
description: Pull the user's merged GitHub PRs, PR reviews and RFC issues with the gh CLI, summarize them into quantified work achievements, and update the resume YAML, then rebuild the PDF. Use when the user asks to sync/update the resume from GitHub, e.g. "拉取我的 GitHub PR 更新简历", "sync my resume with my GitHub contributions".
---

# Sync the resume with GitHub contributions

> **Project root.** All paths and commands below are relative to a checkout of
> [resume-auto-updater](https://github.com/cedar-ai-project/resume-auto-updater) (the directory that
> contains `scripts/build.py`). If this skill was installed elsewhere (e.g. via `npx skills add`) and the
> current directory is not such a checkout, ask the user where it is, or clone it with
> `git clone https://github.com/cedar-ai-project/resume-auto-updater` and `cd` into it first.

**Step 0 — environment.** Run `bash scripts/setup.sh --check` first. If it reports anything
`MISSING` (new machine, rebuilt container), follow the `resume-env-setup` skill
(`skills/resume-env-setup/SKILL.md`) to install it, then continue here.

Follow the content rules in `AGENTS.md`.

## 1. Preconditions

- `gh auth status` must succeed (the `--check` output shows it). If `gh` is missing or not logged
  in, follow step 4 of `resume-env-setup`; the login itself must be done by the user
  (`! gh auth login`).

## 2. Fetch

```bash
python3 scripts/fetch_github.py                       # full history (default)
python3 scripts/fetch_github.py --since 2026-07-01    # only a window, e.g. since last update
```

Use `meta.updated` in the resume YAML as a hint for `--since` when the user only wants new work,
but refresh the highlight totals from a full-history fetch.

## 3. Analyze `data/github/digest.md`

- **Headline totals for the summary**: merged PRs (overall and in the main org), PRs reviewed,
  RFCs authored. Note which window the numbers cover; ask before adding new totals to the summary.
- **Cluster PRs into themes**, not one bullet per PR: group by feature/model/subsystem using title
  tags (`[Perf]`, `[ROCm]`, `[MM]`...) and shared keywords. One theme ≈ one bullet; strong themes
  get 2–4 sub-bullets.
- **Pull measured numbers** from the `> ` lines under each PR (extracted from PR bodies). For details
  look up the PR body in `data/github/contributions.json`. Prefer end-to-end metrics (throughput,
  TTFT, TPOT) over micro-benchmarks; state the condition briefly if it matters (e.g. "Conc=1").
- **Reviews**: count, share in the user's focus area, number merged, distinct authors.
- Low-signal PRs (typo docs, `.gitignore`, version bumps) only count toward totals.

## 4. Update the YAML

- Merge into the matching job/project in `data/resume.zh.yaml`; don't duplicate existing bullets —
  refresh their numbers instead.
- New work goes under the current job with full detail. Link RFCs/key PRs with `#gh(...)`.
  Keep the item order from AGENTS.md: performance work becomes a `<n>` detail under the matching
  model's `[Perf]` item; other tags in the middle; `[Community]` last.
- GitHub counts bound with `#stat(...)` (summary PR total, `[Community]` reviews) refresh by
  themselves from `data/github/stats.json`; check its values look right and never hard-code them.
  Update hard-coded numbers elsewhere (and `highlights` if enabled), `meta.updated`, `meta.sources`.
- If the user keeps an English resume (`data/resume.en.yaml`), ask whether to sync it too.

## 5. Build and verify

`python3 scripts/build.py --preview`, look at the PNGs, fix overflow per AGENTS.md
("Keeping it within the page limit"). Report to the user: what changed, new totals, the PDF path,
and any items you propose to hide or that lack numbers.
