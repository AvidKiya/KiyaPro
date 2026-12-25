#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro · full one-command setup
#
#  After cloning the repo, ONE command does everything:
#
#    bash setup.sh              # files + Ubuntu + free-first AI CLIs + voice + tools
#    bash setup.sh --ai-all     # every AI CLI instead of the free-first set
#    bash setup.sh --ai-none    # launcher + Ubuntu only
#
#  Equivalent to:  bash install.sh --full --yes
#  (After installation, `avid setup` re-runs just the setup part.)
# ─────────────────────────────────────────────────────────────
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$DIR/install.sh" --full --yes "$@"
