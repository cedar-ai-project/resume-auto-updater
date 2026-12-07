---
name: resume-fork-init
description: Make a fork (or a repository created from this template) of resume-auto-updater your own — remove the original author's personal resume data (resume YAML, photo, GitHub data, inputs, generated PDFs, sample screenshots, personal data notice) and replace it with the user's own, then build their first resume. Use when someone who forked/cloned the project wants to start using it, e.g. "我 fork 了这个仓库，帮我换成我自己的数据", "清除作者的数据", "initialize this fork with my resume", "make this repo mine".
---

# Initialize a fork with your own data

> **Project root.** All paths and commands below are relative to the user's fork/checkout of
> [resume-auto-updater](https://github.com/cedar-ai-project/resume-auto-updater) (the directory that
> contains `scripts/build.py`). If the current directory is not one, ask the user where it is.

**Step 0 — environment.** Run `bash scripts/setup.sh --check` first. If it reports anything
`MISSING`, follow the `resume-env-setup` skill (`skills/resume-env-setup/SKILL.md`), then continue.

Follow the content rules in `AGENTS.md`.

## 1. Preview what will be removed

```bash
python3 scripts/reset_data.py --dry-run
```

It lists the original author's files: `data/resume.*.yaml`, `data/photo.*`, `data/github/*`,
`data/inputs/*`, `output/*` and the README sample screenshots `docs/images/resume-sample-*`.
Code, template, scripts, skills and docs are not touched.

- If it says **refusing: you are the original author**, stop: this repository is the author's own
  checkout and running the reset would delete their data. Tell the user and do nothing else.
- Show the list to the user and ask for confirmation. Also ask whether to keep the README sample
  screenshots (they show the original author's resume; usually remove them and add your own later).

## 2. Remove the author's data

```bash
python3 scripts/reset_data.py --yes                 # or add --keep-samples
```

`data/resume.zh.yaml` is now a blank skeleton (copied from `template/resume.example.zh.yaml`) and
`data/github/stats.json` is empty, so `#stat(...)` numbers show a red `?` until step 4 fetches data.

## 3. Author-specific docs

These name the original author; ask the user how to handle each, and keep both READMEs in sync
(`AGENTS.md` rule):

- `PERSONAL_DATA_NOTICE.md`: rewrite it for the user (their name, their data, same terms) if their
  fork will hold their real data, or delete it. In the latter case remove the "Exception: personal
  data" paragraph from the License section of both `README.md` and `README.zh-CN.md`.
- README "Sample" section (both languages): it says the sample comes from the maintainer's data.
  Either keep the section and tell the user to put their own screenshots at
  `docs/images/resume-sample-{1,2}.png`, or remove the section from both READMEs.

Links to the upstream repository (`cedar-ai-project/resume-auto-updater`) in skills and READMEs are
fine to keep.

## 4. Fill in the user's data

1. **Basics**: ask for name, headline, contacts (phone, email, location, GitHub, blog, ...) and an
   optional photo. Put the photo at `data/photo.jpg` and uncomment `basics.photo`. Remove contact
   rows the user does not want.
2. **Content**, from whatever sources the user has (run the matching skill for each):
   - an old resume → `resume-import`;
   - GitHub contributions → first set `meta.github_stats` (`reviews_since`: start of the current job;
     optional `focus.label` / `focus.pattern` regex for the area they work on), then
     `resume-github-sync`;
   - work reports / self-reviews → `resume-from-report`.
3. Replace every remaining placeholder from the skeleton (`你的名字`, `公司`, `项目名称`, ...); delete
   sections the user has nothing for (e.g. leave `projects: []`, it is not rendered).

## 5. Verify

```bash
python3 scripts/build.py --preview
grep -rnI -e '申杉杉' -e 'Shanshan Shen' -e 'shen-shanshan' -e '159-1088-2181' -e 'shanshanshen333' \
  --exclude-dir=.git --exclude-dir=fonts . | grep -v -e 'scripts/reset_data.py' -e 'skills/resume-fork-init/'
```

- The build must succeed and look right in `output/preview/*.png`; no red `?` left in the PDF.
- The grep must print nothing. Excluded on purpose: `scripts/reset_data.py` (keeps the author's
  login to protect the author's own checkout) and this skill (it lists the patterns). Fix anything
  else it finds.

## 6. Git history (tell the user)

The original author's data is still in the fork's **git history**. If the user wants a repository
without it, the simplest options are: create a new repository with GitHub's **Use this template**
(it copies only the latest files, no history), or start a fresh history (`git checkout --orphan`).
Do not rewrite or force-push history without the user's explicit consent.

Finally suggest committing: "Replace the original author's data with my own resume".
