#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro · remote bootstrap
#
#  One-command install + full setup, straight from GitHub:
#
#    curl -fsSL https://raw.githubusercontent.com/AvidKiya/KiyaPro/main/install-remote.sh | bash
#
#  Environment overrides:
#    KIYA_REPO=owner/repo     (default: AvidKiya/KiyaPro)
#    KIYA_BRANCH=main         (default: main)
#    KIYA_SRC=$HOME/path      (where to keep the source clone)
#    KIYA_SETUP=0             (install files only, skip the full setup)
#    (pre-4.4.9 AVID_REPO / AVID_BRANCH / AVID_SRC / AVID_SETUP names still work)
#  Any extra args are forwarded to install.sh (e.g. --ai-all).
# ─────────────────────────────────────────────────────────────
set -euo pipefail

REPO="${KIYA_REPO:-${AVID_REPO:-AvidKiya/KiyaPro}}"
BRANCH="${KIYA_BRANCH:-${AVID_BRANCH:-main}}"
DEST="${KIYA_SRC:-${AVID_SRC:-$HOME/KiyaPro}}"
case "$DEST" in
  ""|"/"|"."|".."|"$HOME")
    printf 'Refusing unsafe KIYA_SRC/AVID_SRC: %s\n' "$DEST" >&2; exit 1 ;;
esac

if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
  printf 'curl/wget not found — install it first: pkg install -y curl\n' >&2
  exit 1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

URL="https://github.com/$REPO/archive/refs/heads/$BRANCH.tar.gz"
printf 'Downloading %s (%s)…\n' "$REPO" "$BRANCH"
if command -v curl >/dev/null 2>&1; then
  curl -fsSL "$URL" -o "$TMP/src.tgz"
else
  wget -qO "$TMP/src.tgz" "$URL"
fi

mkdir -p "$TMP/x"
tar xzf "$TMP/src.tgz" -C "$TMP/x"
SRC="$(find "$TMP/x" -maxdepth 1 -mindepth 1 -type d | head -n 1)"
[ -n "$SRC" ] && [ -f "$SRC/install.sh" ] || { printf 'Downloaded archive looks wrong (no install.sh).\n' >&2; exit 1; }

mkdir -p "$(dirname "$DEST")"
rm -rf "$DEST"
cp -R "$SRC" "$DEST"
printf 'Source kept at: %s\n' "$DEST"

cd "$DEST"
rm -rf "$TMP"
trap - EXIT
if [ "${KIYA_SETUP:-${AVID_SETUP:-1}}" = "1" ]; then
  exec bash install.sh --full --yes "$@"
else
  exec bash install.sh --yes "$@"
fi
