---
name: resume-env-setup
description: Prepare a machine for resume-auto-updater — clone the repo if needed, then check and install everything the resume workflows need (Python 3 + PyYAML, curl/unzip/tar, Typst, IBM Plex / Noto Serif SC / Font Awesome fonts, GitHub CLI and login). Run it automatically before any other resume skill whenever `bash scripts/setup.sh --check` reports something missing (typical on a new machine or a rebuilt container). Also use when the user asks, e.g. "准备简历环境", "新机器上配置一下简历工具", "set up the resume tool on this machine".
---

# Prepare the environment

Run this before `resume-github-sync`, `resume-from-report`, `resume-import` or `resume-build`
whenever the quick check below fails. On an already prepared machine it takes a second and
changes nothing.

## 1. Find or clone the project

Work from a checkout of [resume-auto-updater](https://github.com/cedar-ai-project/resume-auto-updater)
(the directory containing `scripts/setup.sh`). If the current directory is not one:

1. Ask the user whether they already have a checkout elsewhere and `cd` into it.
2. Otherwise clone it: `git clone https://github.com/cedar-ai-project/resume-auto-updater` and `cd`
   into it. The user's resume data (`data/`) comes with the repository.

## 2. Quick check

```bash
bash scripts/setup.sh --check
```

Prints `ok` / `MISSING` per item and exits 1 if anything needed for building is missing.
If everything is `ok`, skip to step 5.

## 3. Install what is missing

```bash
bash scripts/setup.sh
```

Idempotent; each step is skipped when already done. It installs:

| Item | How | Where |
|---|---|---|
| PyYAML | `pip install --user pyyaml` | user site-packages |
| Typst | official release binary (Linux x86_64/aarch64), Homebrew on macOS | `/usr/local/bin`, or `~/.local/bin` without write access |
| IBM Plex Serif / Mono | IBM/plex GitHub releases | `fonts/` (git-ignored) |
| Noto Serif SC | notofonts/noto-cjk releases (~70 MB download) | `fonts/` |
| Font Awesome Free 7 | FortAwesome releases | `fonts/` |

It stops with a clear message if `python3`, `curl`, `unzip` or `tar` is absent. Install those with
the system package manager (`apt install curl unzip`, `brew install ...`), asking the user first if
that needs `sudo`.

If `typst` was installed to `~/.local/bin` and is not found afterwards, add it to `PATH`
(`export PATH="$HOME/.local/bin:$PATH"`) for the session and tell the user to add it to their
shell profile.

Downloads come from GitHub; if they fail (no network, proxy), report the failing URL from the
script output to the user instead of retrying in a loop.

## 4. GitHub CLI (only for `resume-github-sync`)

Needed only to pull PRs/reviews. Skip if the user is just building or editing the resume.

- **Install `gh`** if missing ([official instructions](https://github.com/cli/cli#installation)):
  - Debian/Ubuntu: add the official apt repository, then `apt install gh`
    ([steps](https://github.com/cli/cli/blob/trunk/docs/install_linux.md)); `sudo` may be needed.
  - macOS: `brew install gh`.
  - Conda: `conda install -c conda-forge gh`.
- **Log in**: `gh auth login` is interactive, so the user must run it themselves. Ask them to type
  `! gh auth login` in the prompt, then verify with `gh auth status`.

## 5. Verify

```bash
bash scripts/setup.sh --check
python3 scripts/build.py --out /tmp/resume-env-test.pdf
```

The build must print `wrote ... (N page(s))`. Then continue with the task the user asked for.
Tell the user briefly what was installed (or that everything was already in place).
