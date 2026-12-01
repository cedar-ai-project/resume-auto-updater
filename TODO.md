# TODO

## Planned

- [ ] **多主题切换（配色、样式等）** / Multiple themes (color schemes, styles)
  - `template/resume.typ` already keeps colors in one `theme` dictionary; extract it into
    `template/themes/*.typ` (or a `themes:` map) and select via `layout.theme` in the YAML /
    `--theme` in `scripts/build.py`.
  - Candidate variants: classic navy (current), minimal monochrome, warm accent, two-column sidebar.
- [ ] **不公开个人数据 + 使用虚拟人物用于样例** / Keep personal data out of git, ship a fictional sample
  - Move the real resume, photo, reports and generated PDFs to a git-ignored location
    (e.g. `data/` ignored, `examples/` committed), and remove `references/` from history if needed.
    Until then, `PERSONAL_DATA_NOTICE.md` keeps all rights reserved on that data.
  - Add `examples/resume.zh.yaml` + `examples/resume.en.yaml` for a fictional open-source developer,
    plus a placeholder avatar, and a rendered sample PDF/PNG for the README.

## Ideas

- [ ] Standalone CLI mode that calls an LLM API directly (for use without a coding agent).
- [ ] Fetch GitLab / Gitee contributions in addition to GitHub.
