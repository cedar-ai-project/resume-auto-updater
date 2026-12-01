#!/usr/bin/env bash
# Install everything needed to build resumes:
#   - Typst (PDF typesetting engine)        -> /usr/local/bin or ~/.local/bin
#   - Noto Sans SC (CJK + Latin text font)  -> ./fonts
#   - Font Awesome Free (icons)             -> ./fonts
# Each step is skipped if already done. Re-run safely at any time.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FONT_DIR="$ROOT/fonts"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

NOTO_URL="https://github.com/notofonts/noto-cjk/releases/download/Sans2.004/18_NotoSansSC.zip"
FA_VERSION="7.3.1"
FA_URL="https://github.com/FortAwesome/Font-Awesome/releases/download/${FA_VERSION}/fontawesome-free-${FA_VERSION}-desktop.zip"

log() { printf '\033[1;34m[setup]\033[0m %s\n' "$*"; }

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

# ---------------------------------------------------------------- Noto Sans SC
if ls "$FONT_DIR"/NotoSansSC-*.otf >/dev/null 2>&1; then
  log "Noto Sans SC already present"
else
  log "downloading Noto Sans SC (~50MB)"
  curl -fsSL -o "$TMP/noto.zip" "$NOTO_URL"
  unzip -q -o "$TMP/noto.zip" -d "$TMP/noto"
  for w in Light Regular Medium Bold; do
    find "$TMP/noto" -name "NotoSansSC-${w}.otf" -exec cp {} "$FONT_DIR/" \;
  done
fi

# ---------------------------------------------------------------- Font Awesome
if ls "$FONT_DIR"/Font*Awesome*.otf >/dev/null 2>&1; then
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
