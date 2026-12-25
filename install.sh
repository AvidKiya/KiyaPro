#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro · installer
#
#  Usage:
#    bash install.sh [--minimal] [--with-fish|--no-fish]
#                    [--skip-pkg] [--dry-run] [--yes]
#                    [--full] [--ai-free|--ai-all|--ai-none]
#                    [--force-config] [--help]
#  --full = after installing, run the FULL setup automatically:
#           Ubuntu + patch + AI CLIs (free-first by default) +
#           capability tools + offline voice pack. One command.
#
#  Guarantees (vs. the original installer):
#    • ~/.bashrc is NEVER rewritten from zero — a marked block
#      is inserted (and refreshed on re-install), with a
#      timestamped backup first.
#    • Your existing config is kept (backup + --force-config
#      to overwrite intentionally).
#    • Re-running install.sh is safe (idempotent).
#    • Missing optional pieces (web/, themes…) never abort
#      the whole installation.
# ─────────────────────────────────────────────────────────────
set -euo pipefail

MARK_BEGIN="# >>> KIYA_LAUNCHER >>>"
MARK_END="# <<< KIYA_LAUNCHER <<<"
OLD_MARK_BEGIN="# >>> AVID_KIYA_LAUNCHER >>>" # pre-rename (v4.4.9 migration)
OLD_MARK_END="# <<< AVID_KIYA_LAUNCHER <<<"

# ── options ──────────────────────────────────────────────────
MINIMAL=0; SKIP_PKG=0; DRY_RUN=0; YES=0; FORCE_CONFIG=0
FULL="${KIYA_FULL:-0}"; SETUP_AI="free"
FISH_MODE=""   # "", "with", "without"
for arg in "$@"; do
  case "$arg" in
    --minimal) MINIMAL=1 ;;
    --with-fish) FISH_MODE="with" ;;
    --no-fish) FISH_MODE="without" ;;
    --skip-pkg) SKIP_PKG=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) YES=1 ;;
    --force-config) FORCE_CONFIG=1 ;;
    --full|--setup) FULL=1 ;;
    --ai-free) SETUP_AI="free" ;;
    --ai-all) SETUP_AI="all" ;;
    --ai-none) SETUP_AI="none" ;;
    --help|-h)
      sed -n '2,28p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *) printf 'Unknown option: %s (try --help)\n' "$arg" >&2; exit 2 ;;
  esac
done
case "$FULL" in 1) ;; *) FULL=0 ;; esac
case "$SETUP_AI" in free|all|none) ;; *) SETUP_AI=free ;; esac
WITH_FISH=1
[ "$MINIMAL" = "1" ] && [ -z "$FISH_MODE" ] && WITH_FISH=0
[ "$FISH_MODE" = "without" ] && WITH_FISH=0
[ "$FISH_MODE" = "with" ] && WITH_FISH=1

# ── paths ────────────────────────────────────────────────────
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="${AK_DIR:-${AK_APP_DIR:-$HOME/.termux-kiya}}"
BASHRC_FILE="$HOME/.bashrc"
FISH_CONF="$HOME/.config/fish/conf.d/kiya-launcher.fish"
STAMP="$(date '+%Y%m%d-%H%M%S' 2>/dev/null || date '+%s')"

# ── tiny output helpers (standalone: libs aren't installed yet) ──
step() { printf '\n\033[36m▶ %s\033[0m\n' "$*"; }
ok()   { printf '\033[32m[✓]\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[!]\033[0m %s\n' "$*"; }
err()  { printf '\033[31m[x]\033[0m %s\n' "$*" >&2; }

run() { # run a command unless --dry-run
  if [ "$DRY_RUN" = "1" ]; then printf '  [dry-run] %s\n' "$*"; else "$@"; fi
}

# run_bounded SECONDS LABEL CMD... — network install with a visible
# heartbeat instead of silence: updates elapsed time every 10s,
# kills at SECONDS, shows the log tail on failure/timeout.
run_bounded() {
  local secs="$1" label="$2"; shift 2
  local log pid elapsed rc
  log="$(mktemp)"
  "$@" >"$log" 2>&1 &
  pid=$!
  elapsed=0
  printf '  … %s (0s)\r' "$label"
  while kill -0 "$pid" 2>/dev/null; do
    sleep 2
    elapsed=$((elapsed + 2))
    if [ "$elapsed" -ge "$secs" ]; then
      kill "$pid" 2>/dev/null
      sleep 2
      kill -9 "$pid" 2>/dev/null
      wait "$pid" 2>/dev/null
      printf '\r\033[K'
      warn "$label timed out after ${secs}s — skipped (re-run setup to retry)"
      tail -n 5 "$log" 2>/dev/null | sed 's/^/    /'
      rm -f "$log"
      return 124
    fi
    if [ $((elapsed % 10)) -eq 0 ]; then
      printf '  … %s (%ss)\r' "$label" "$elapsed"
    fi
  done
  wait "$pid"; rc=$?
  printf '\r\033[K'
  if [ "$rc" = "0" ]; then
    ok "$label done (${elapsed}s)"
  else
    warn "$label failed (rc=$rc, ${elapsed}s) — last output:"
    tail -n 8 "$log" 2>/dev/null | sed 's/^/    /'
  fi
  rm -f "$log"
  return "$rc"
}
_same_path() { # _same_path A B — true if A and B resolve to the same path
  [ "$1" = "$2" ] && return 0
  command -v readlink >/dev/null 2>&1 || return 1
  local _a _d
  _a="$(readlink -f "$1" 2>/dev/null)" && _d="$(readlink -f "$2" 2>/dev/null)" && [ -n "$_a" ] && [ "$_a" = "$_d" ]
}
copy_path() { # copy_path SRC DST
  if [ "$DRY_RUN" = "1" ]; then
    printf '  [dry-run] cp -R %s → %s\n' "$1" "$2"
  elif _same_path "$1" "$2"; then
    # update-in-place: SRC == DST (installing from the app dir itself).
    # rm -rf + cp would delete the source first — and set -e kills the
    # installer with a half-deleted app dir (real-device casualty:
    # `kiya update` deleted lib/, then died on cp cannot stat).
    # The files are already the new copies (ak_update_apply copied the
    # tarball over AK_DIR before running us), so skipping is correct.
    printf '  [skip] %s (already in place)\n' "$1"
  else
    mkdir -p "$(dirname "$2")"
    rm -rf "$2" 2>/dev/null || true
    cp -R "$1" "$2"
  fi
}
backup_file() { # backup_file FILE  (no-op in dry-run / when missing)
  [ -f "$1" ] || return 0
  if [ "$DRY_RUN" = "1" ]; then
    printf '  [dry-run] backup %s\n' "$1"; return 0
  fi
  cp -p "$1" "$1.pre-kiya-$STAMP" && ok "Backup: $1.pre-kiya-$STAMP"
}
strip_block() { # strip_block FILE [BEGIN END] — removes our marked block (awk, exact lines)
  local f="$1" b="${2:-$MARK_BEGIN}" e="${3:-$MARK_END}" tmp
  [ -f "$f" ] || return 0
  tmp="$(mktemp)"
  awk -v b="$b" -v e="$e" '
    $0 == b {skip=1; next}
    $0 == e {skip=0; next}
    !skip {print}
  ' "$f" > "$tmp"
  cat "$tmp" > "$f"; rm -f "$tmp"
}

# ── preflight ────────────────────────────────────────────────
printf '\n\033[1mKiya Pro · installer\033[0m\n'
for req in "scripts/launcher.sh" "bin/kiya" "lib/ui.sh" \
           "lib/ubuntu.sh" "scripts/ubuntu-patch.sh" "config.example"; do
  [ -f "$PROJECT_DIR/$req" ] || { err "Missing required file: $req — run install.sh from the project folder."; exit 1; }
done
[ -f "$PROJECT_DIR/web/app.py" ] || warn "web/app.py not found — web dashboard will be unavailable (non-fatal)."

IS_TERMUX=0; command -v pkg >/dev/null 2>&1 && IS_TERMUX=1
if [ "$IS_TERMUX" = "0" ] && [ "$SKIP_PKG" = "0" ] && [ "$DRY_RUN" = "0" ]; then
  err "This installer targets Termux (the 'pkg' command was not found)."
  err "Outside Termux use:  bash install.sh --skip-pkg   (file layout / testing only)"
  exit 1
fi
[ "$IS_TERMUX" = "0" ] && warn "Not running in Termux — package steps will be skipped."

# ── 1 · packages ─────────────────────────────────────────────
step "[1/7] Termux packages"
if [ "$SKIP_PKG" = "1" ] || [ "$IS_TERMUX" = "0" ]; then
  warn "Skipping pkg steps (--skip-pkg or non-Termux)."
else
  run pkg update -y || warn "pkg update had errors (continuing)"
  if [ "$YES" = "1" ]; then run pkg upgrade -y || true; else run pkg upgrade || true; fi

  ESSENTIAL=(git curl wget nano proot-distro ca-certificates)
  DEV=(python ruby nodejs openssh tmux jq ripgrep fd bat eza fzf htop tree unzip zip termux-api ncurses-utils)
  PROFILE_PKGS=("${ESSENTIAL[@]}")
  [ "$MINIMAL" = "0" ] && PROFILE_PKGS+=("${DEV[@]}")
  [ "$WITH_FISH" = "1" ] && PROFILE_PKGS+=(fish)
  ok "Installing: ${PROFILE_PKGS[*]}"
  run pkg install -y "${PROFILE_PKGS[@]}" || warn "some packages failed (see pkg output above)"

  if [ "$SKIP_PKG" = "0" ] && command -v termux-setup-storage >/dev/null 2>&1; then
    run termux-setup-storage || true
  fi
fi

# ── 2 · fish theme (Termux side, optional) ───────────────────
step "[2/7] fish + Oh My Fish + batman (Termux side)"
if [ "$WITH_FISH" = "1" ] && command -v fish >/dev/null 2>&1 && [ "$DRY_RUN" = "0" ]; then
  # Bounded + non-interactive (see ubuntu-patch.sh): a stalled network
  # must skip this cosmetic step, never hang the installer.
  run_bounded 120 "Oh My Fish (Termux)" fish -c 'type -q omf; or curl -fsSL --connect-timeout 10 --max-time 30 https://raw.githubusercontent.com/oh-my-fish/oh-my-fish/master/bin/install | fish' </dev/null || warn "Oh My Fish install failed/timed out (fish itself is fine)"
  if ! fish -c 'type -q omf' </dev/null 2>/dev/null; then
    warn "Oh My Fish (Termux): primary source failed — trying github.com fallback"
    run_bounded 120 "Oh My Fish fallback (Termux)" fish -c 'type -q omf; or curl -fsSL --connect-timeout 10 --max-time 30 https://github.com/oh-my-fish/oh-my-fish/raw/master/bin/install | fish' </dev/null || warn "Oh My Fish install failed/timed out on both routes (fish itself is fine)"
  fi
  run_bounded 90 "batman theme (Termux)" fish -c 'omf install batman' </dev/null || true
  if timeout 30 fish -c 'omf theme batman' </dev/null >/dev/null 2>&1 || timeout 30 fish -c 'omf batman' </dev/null >/dev/null 2>&1; then
    ok "batman theme active ✓"
  else
    warn "batman theme could not be activated (fish/OMF themselves are fine) — retry anytime: fish -c 'omf theme batman'"
  fi
  ok "fish theme step done (failures are non-fatal)."
else
  warn "Skipped (minimal / --no-fish / fish unavailable)."
fi

# ── 3 · copy files ───────────────────────────────────────────
# ── rename migration: ~/.termux-avid-kiya → ~/.termux-kiya (v4.4.9) ──────
# Only when this install resolved to the OLD app dir (AK_DIR inherited from
# a pre-rename shell, or update-in-place). The old install (config, ai.env,
# logs) is carried over; the old dir is removed at step 7.
OLD_APP_DIR="$HOME/.termux-avid-kiya"
KIYA_MIGRATED=0
if [ "$DRY_RUN" = "0" ] && [ -d "$OLD_APP_DIR" ] && [ "$APP_DIR" = "$OLD_APP_DIR" ]; then
  APP_DIR="$HOME/.termux-kiya"; export AK_DIR="$APP_DIR" AK_APP_DIR="$APP_DIR"
  if [ ! -d "$APP_DIR" ]; then
    mkdir -p "$APP_DIR"
    cp -a "$OLD_APP_DIR/." "$APP_DIR/" 2>/dev/null || true
    ok "Renamed app dir: $OLD_APP_DIR → $APP_DIR (config/ai.env/logs preserved)"
  else
    [ ! -f "$APP_DIR/config" ] && [ -f "$OLD_APP_DIR/config" ] && cp "$OLD_APP_DIR/config" "$APP_DIR/config" 2>/dev/null || true
    [ ! -f "$APP_DIR/ai.env" ] && [ -f "$OLD_APP_DIR/ai.env" ] && cp "$OLD_APP_DIR/ai.env" "$APP_DIR/ai.env" 2>/dev/null || true
    ok "App dir renamed to $APP_DIR (existing config/ai.env kept)"
  fi
  KIYA_MIGRATED=1
fi

step "[3/7] Installing files → $APP_DIR"
run mkdir -p "$APP_DIR/lib" "$APP_DIR/scripts" "$APP_DIR/bin"
copy_path "$PROJECT_DIR/lib"      "$APP_DIR/lib"
copy_path "$PROJECT_DIR/scripts"  "$APP_DIR/scripts"
copy_path "$PROJECT_DIR/bin"      "$APP_DIR/bin"
[ -d "$PROJECT_DIR/web" ] && copy_path "$PROJECT_DIR/web" "$APP_DIR/web"
[ -d "$PROJECT_DIR/docs" ] && copy_path "$PROJECT_DIR/docs" "$APP_DIR/docs"
for extra in config.example ai.env.example update.sh uninstall.sh setup.sh install-remote.sh; do
  # same-file cp on update-in-place would error out — skip when identical
  [ -f "$PROJECT_DIR/$extra" ] && ! _same_path "$PROJECT_DIR/$extra" "$APP_DIR/$extra" && { run cp "$PROJECT_DIR/$extra" "$APP_DIR/$extra"; }
done
if [ "$DRY_RUN" = "0" ]; then
  chmod +x "$APP_DIR/bin/kiya" "$APP_DIR/scripts/"*.sh "$APP_DIR/"*.sh 2>/dev/null || true
fi

# ── 4 · config (never clobber the user's) ────────────────────
step "[4/7] Config"
if [ -f "$APP_DIR/config" ] && [ "$FORCE_CONFIG" = "0" ]; then
  backup_file "$APP_DIR/config"
  ok "Keeping your existing config ($APP_DIR/config)."
elif [ -f "$APP_DIR/config" ]; then
  backup_file "$APP_DIR/config"
  run cp "$PROJECT_DIR/config.example" "$APP_DIR/config"
  ok "Config overwritten from config.example (--force-config)."
else
  run cp "$PROJECT_DIR/config.example" "$APP_DIR/config"
  ok "Config created from config.example."
fi
[ "$DRY_RUN" = "0" ] && chmod 600 "$APP_DIR/config" "$APP_DIR/ai.env" 2>/dev/null || true
if [ -f "$APP_DIR/ai.env" ]; then
  ok "Keeping your existing ai.env (API keys)."
else
  run cp "$PROJECT_DIR/ai.env.example" "$APP_DIR/ai.env"
  ok "ai.env created — add provider keys with: kiya ai providers"
fi

# ── 5 · ~/.bashrc block (insert/refresh, never rewrite) ──────
step "[5/7] Startup hook in ~/.bashrc (your file is preserved)"
touch "$BASHRC_FILE" 2>/dev/null || true
if [ "$DRY_RUN" = "0" ]; then
  backup_file "$BASHRC_FILE"
  strip_block "$BASHRC_FILE" "$OLD_MARK_BEGIN" "$OLD_MARK_END" # pre-rename block (v4.4.9)
  strip_block "$BASHRC_FILE"
  cat >> "$BASHRC_FILE" <<EOF

$MARK_BEGIN
# Kiya Pro — managed block.
# Remove with uninstall.sh. Disable per-shell with: export AK_NO_LAUNCHER=1
if [ -f "$APP_DIR/scripts/launcher.sh" ]; then
  . "$APP_DIR/scripts/launcher.sh"
fi
$MARK_END
EOF
  ok "Launcher block installed in ~/.bashrc"
else
  printf '  [dry-run] would insert marked block into %s\n' "$BASHRC_FILE"
fi

# ── 6 · fish hook (optional) ─────────────────────────────────
step "[6/7] fish compatibility hook"
if [ "$WITH_FISH" = "1" ]; then
  if [ "$DRY_RUN" = "0" ]; then
    mkdir -p "$(dirname "$FISH_CONF")"
    backup_file "$FISH_CONF"
    cat > "$FISH_CONF" <<EOF
# >>> KIYA_LAUNCHER >>>
# At the first interactive fish session, open the Kiya hub once — you
# never have to type `kiya` (AK_STARTUP_MENU=0 disables this).
if status is-interactive
    if not set -q AK_LAUNCHER_SHOWN; and test -x "$APP_DIR/bin/kiya"
        if set -q AK_STARTUP_MENU; and test "$AK_STARTUP_MENU" = "0"
        else
            set -gx AK_LAUNCHER_SHOWN 1
            $APP_DIR/bin/kiya
        end
    end
end
# <<< KIYA_LAUNCHER <<<
EOF
    ok "fish hook installed: $FISH_CONF"
    rm -f "$HOME/.config/fish/conf.d/avid-launcher.fish" 2>/dev/null || true # pre-rename hook, removed (v4.4.9)
  else
    printf '  [dry-run] would write %s\n' "$FISH_CONF"
  fi
else
  warn "Skipped (--no-fish / --minimal)."
fi
# pre-rename fish hook cleanup (v4.4.9) — also when the fish step is skipped
rm -f "$HOME/.config/fish/conf.d/avid-launcher.fish" 2>/dev/null || true

# ── 7 · `kiya` command symlink ───────────────────────────────
step "[7/7] 'kiya' command"
BIN_DIR=""
if [ -n "${PREFIX:-}" ]; then BIN_DIR="$PREFIX/bin"
else BIN_DIR="$HOME/.local/bin"; fi
if [ "$DRY_RUN" = "0" ]; then
  mkdir -p "$BIN_DIR"
  ln -sf "$APP_DIR/bin/kiya" "$BIN_DIR/kiya"
  [ -L "$BIN_DIR/avid" ] && rm -f "$BIN_DIR/avid" 2>/dev/null || true # pre-rename command, removed (v4.4.9)
  [ -L "$HOME/.local/bin/avid" ] && rm -f "$HOME/.local/bin/avid" 2>/dev/null || true
  ok "Symlink: $BIN_DIR/kiya → $APP_DIR/bin/kiya"
else
  printf '  [dry-run] ln -sf %s/bin/kiya %s/kiya\n' "$APP_DIR" "$BIN_DIR"
fi

# ── finish rename migration (v4.4.9): drop the old app dir ──────────────
if [ "${KIYA_MIGRATED:-0}" = "1" ] && [ "$DRY_RUN" = "0" ] && [ -d "$OLD_APP_DIR" ] && [ -f "$APP_DIR/config" ]; then
  if [ "$PROJECT_DIR" != "$OLD_APP_DIR" ]; then
    rm -rf "$OLD_APP_DIR" && ok "Removed old app dir $OLD_APP_DIR"
  else
    # update-in-place: this script itself lives in the old dir — remove deferred
    ( sleep 3; rm -rf "$OLD_APP_DIR" ) >/dev/null 2>&1 &
    ok "Old app dir $OLD_APP_DIR will be removed automatically (rename migration)"
  fi
fi

# ── done ─────────────────────────────────────────────────────

# ── 8 · full auto-setup (only with --full) ───────────────────
if [ "$FULL" = "1" ]; then
  step "[8/8] Full setup — Ubuntu + AI CLIs + voice + tools"
  if [ "$DRY_RUN" = "1" ]; then
    printf '  [dry-run] would run: kiya setup %s\n' "$SETUP_AI"
  elif [ "$IS_TERMUX" = "1" ]; then
    "$APP_DIR/bin/kiya" setup "$SETUP_AI" || warn "Full setup partially failed — finish anytime with: kiya setup"
  else
    warn "Full setup needs Termux — skipped here (on the phone run: kiya setup)."
  fi
fi

printf '\n\033[1;32m[✓] Installation complete.\033[0m\n'
printf '  App dir : %s\n  Config  : %s/config\n  Logs    : %s/logs/\n' "$APP_DIR" "$APP_DIR" "$APP_DIR"
printf '\nRestart Termux, or run:  exec bash -i\n'
case "${SHELL:-}" in
  *fish*) printf '\033[33m[!] You are inside fish — do NOT run `source ~/.bashrc`.\033[0m\n      Use: exec bash -i\n' ;;
esac
printf '\nFirst time in Ubuntu? Choose menu option 3 once (install + patch).\n'
printf 'Then option 2 opens a real Ubuntu shell. Full hub anytime:  kiya\n'
printf 'فارسی: برای دیدن راهنما فایل docs/README.fa.md را بخوانید.\n\n'
