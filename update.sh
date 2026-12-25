#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro · updater
#  Run from a git checkout:   bash update.sh [--skip-pkg|--dry-run|...]
#  (extra args are forwarded to install.sh)
# ─────────────────────────────────────────────────────────────
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ ! -d "$PROJECT_DIR/.git" ]; then
  printf '[x] This copy is not a git checkout (installed copies live in ~/.termux-avid-kiya).\n' >&2
  printf '    To update, clone/pull the repository and run ./update.sh from there:\n' >&2
  printf '      git clone <repo-url> && cd <repo> && bash update.sh\n' >&2
  exit 1
fi

command -v git >/dev/null 2>&1 || { printf '[x] git is required to update.\n' >&2; exit 1; }

printf '[▶] Pulling latest version (fast-forward only)…\n'
git -C "$PROJECT_DIR" pull --ff-only

printf '[▶] Re-installing files (your config and ~/.bashrc are preserved)…\n'
exec bash "$PROJECT_DIR/install.sh" "$@"
