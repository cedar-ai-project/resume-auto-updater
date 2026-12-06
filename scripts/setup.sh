#!/usr/bin/env bash
# Install everything needed to build resumes:
#   - PyYAML (used by scripts/build.py)     -> pip --user, if missing
#   - Typst (PDF typesetting engine)        -> /usr/local/bin or ~/.local/bin
#   - IBM Plex Serif / Mono (Latin text)    -> ./fonts
#   - Noto Serif SC (CJK text)              -> ./fonts
#   - Font Awesome Free (icons)             -> ./fonts
# The font choice follows the LaTeX `resume` class by Weitian LI.
# Each step is skipped if already done. Re-run safely at any time.
#
# Usage:
#   bash scripts/setup.sh           install whatever is missing
#   bash scripts/setup.sh --check   only report status; exit 1 if something needed to build is missing
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FONT_DIR="$ROOT/fonts"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

NOTO_URL="https://github.com/notofonts/noto-cjk/releases/download/Serif2.003/14_NotoSerifSC.zip"
PLEX_SERIF_URL="https://github.com/IBM/plex/releases/download/%40ibm/plex-serif%402.0.0/ibm-plex-serif.zip"
PLEX_MONO_URL="https://github.com/IBM/plex/releases/download/%40ibm/plex-mono%402.5.0/ibm-plex-mono.zip"
FA_VERSION="7.3.1"
FA_URL="https://github.com/FortAwesome/Font-Awesome/releases/download/${FA_VERSION}/fontawesome-free-${FA_VERSION}-desktop.zip"

log() { printf '\033[1;34m[setup]\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m[setup]\033[0m %s\n' "$*" >&2; exit 1; }

have_fonts() { ls "$FONT_DIR"/$1 >/dev/null 2>&1; }

# ---------------------------------------------------------------- --check
if [[ "${1:-}" == "--check" ]]; then
  missing=0
  check() {  # check <name> <required: yes|no> <command...>
    local name="$1" required="$2"; shift 2
    if "$@" >/dev/null 2>&1; then printf '  ok       %s\n' "$name"
    elif [[ "$required" == yes ]]; then printf '  MISSING  %s\n' "$name"; missing=1
    else printf '  missing  %s (optional)\n' "$name"
    fi
  }
  echo "Build requirements:"
  check "python3"                      yes command -v python3
  check "PyYAML"                       yes python3 -c "import yaml"
  check "curl / unzip / tar"           yes bash -c "command -v curl && command -v unzip && command -v tar"
  check "typst"                        yes command -v typst
  check "font: Noto Serif SC"          yes have_fonts "NotoSerifSC-*.otf"
  check "font: IBM Plex Serif"         yes have_fonts "IBMPlexSerif-*.otf"
  check "font: IBM Plex Mono"          yes have_fonts "IBMPlexMono-*.otf"
  check "font: Font Awesome"           yes have_fonts "Font*Awesome*.otf"
  echo "GitHub sync (resume-github-sync only):"
  check "gh (GitHub CLI)"              no  command -v gh
  check "gh logged in (gh auth login)" no  gh auth status
  exit "$missing"
fi

# ---------------------------------------------------------------- prerequisites
for cmd in python3 curl unzip tar; do
  command -v "$cmd" >/dev/null 2>&1 || fail "'$cmd' is required. Install it with your package manager (e.g. apt install $cmd / brew install $cmd)."
done

# ---------------------------------------------------------------- PyYAML
if python3 -c "import yaml" >/dev/null 2>&1; then
  log "PyYAML already installed"
else
  log "installing PyYAML"
  python3 -m pip install --user pyyaml >/dev/null 2>&1 \
    || python3 -m pip install --user --break-system-packages pyyaml >/dev/null 2>&1 \
    || fail "could not install PyYAML; install it manually (pip install pyyaml / apt install python3-yaml)"
fi

# ---------------------------------------------------------------- Typst
if command -v typst >/dev/null 2>&1; then
  log "typst already installed: $(typst --version)"
else
  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64)  TARGET="x86_64-unknown-linux-musl" ;;
    Linux-aarch64) TARGET="aarch64-unknown-linux-musl" ;;
    Darwin-*)      log "macOS detected, installing via Homebrew"; brew install typst; TARGET="" ;;
    *) echo "Unsupported platform; install Typst manually: https://github.com/typst/typst#installation" >&2; exit 1 ;;
  esac
  if [[ -n "${TARGET:-}" ]]; then
    log "downloading typst ($TARGET)"
    curl -fsSL -o "$TMP/typst.tar.xz" "https://github.com/typst/typst/releases/latest/download/typst-${TARGET}.tar.xz"
    tar -xf "$TMP/typst.tar.xz" -C "$TMP"
    BIN_DIR="/usr/local/bin"
    [[ -w "$BIN_DIR" ]] || { BIN_DIR="$HOME/.local/bin"; mkdir -p "$BIN_DIR"; }
    install -m755 "$TMP/typst-${TARGET}/typst" "$BIN_DIR/typst"
    log "installed $("$BIN_DIR/typst" --version) to $BIN_DIR"
  fi
fi

mkdir -p "$FONT_DIR"

# ---------------------------------------------------------------- Noto Serif SC
if have_fonts "NotoSerifSC-*.otf"; then
  log "Noto Serif SC already present"
else
  log "downloading Noto Serif SC (~70MB)"
  curl -fsSL -o "$TMP/noto.zip" "$NOTO_URL"
  unzip -q -o "$TMP/noto.zip" -d "$TMP/noto"
  for w in Regular Medium SemiBold Bold; do
    find "$TMP/noto" -name "NotoSerifSC-${w}.otf" -exec cp {} "$FONT_DIR/" \;
  done
fi

# ---------------------------------------------------------------- IBM Plex Serif / Mono
for fam in Serif Mono; do
  if have_fonts "IBMPlex${fam}-*.otf"; then
    log "IBM Plex ${fam} already present"
  else
    log "downloading IBM Plex ${fam}"
    url_var="PLEX_$(echo "$fam" | tr '[:lower:]' '[:upper:]')_URL"
    curl -fsSL -o "$TMP/plex-${fam}.zip" "${!url_var}"
    unzip -q -o "$TMP/plex-${fam}.zip" -d "$TMP/plex-${fam}"
    for w in Regular Italic Medium SemiBold Bold BoldItalic; do
      find "$TMP/plex-${fam}" -path "*otf*" -name "IBMPlex${fam}-${w}.otf" -exec cp {} "$FONT_DIR/" \;
    done
  fi
done

# ---------------------------------------------------------------- Font Awesome
if have_fonts "Font*Awesome*.otf"; then
  log "Font Awesome already present"
else
  log "downloading Font Awesome Free ${FA_VERSION}"
  curl -fsSL -o "$TMP/fa.zip" "$FA_URL"
  unzip -q -o "$TMP/fa.zip" -d "$TMP/fa"
  find "$TMP/fa" -name "*.otf" -exec cp {} "$FONT_DIR/" \;
fi

# ---------------------------------------------------------------- GitHub CLI hint
if ! command -v gh >/dev/null 2>&1; then
  log "GitHub CLI (gh) not found. Install it from https://cli.github.com/ and run: gh auth login"
elif ! gh auth status >/dev/null 2>&1; then
  log "GitHub CLI found but not logged in. Run: gh auth login"
else
  log "GitHub CLI ready"
fi

log "done. Fonts in $FONT_DIR:"
ls -1 "$FONT_DIR"
