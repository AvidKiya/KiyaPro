#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro · uninstaller
#
#    bash uninstall.sh [--yes] [--purge] [--remove-ubuntu] [--dry-run]
#
#  • Removes ONLY our marked block from ~/.bashrc (backup first)
#  • Removes the fish hook + `avid` symlink
#  • App dir is kept unless you confirm (or pass --purge)
#  • Ubuntu container is kept unless you pass --remove-ubuntu
#    AND type REMOVE
# ─────────────────────────────────────────────────────────────
set -euo pipefail

MARK_BEGIN="# >>> AVID_KIYA_LAUNCHER >>>"
MARK_END="# <<< AVID_KIYA_LAUNCHER <<<"
APP_DIR="${AK_DIR:-${AK_APP_DIR:-$HOME/.termux-avid-kiya}}"
YES=0; PURGE=0; REMOVE_UBUNTU=0; DRY_RUN=0

for arg in "$@"; do
  case "$arg" in
    --yes|-y) YES=1 ;;
    --purge) PURGE=1 ;;
    --remove-ubuntu) REMOVE_UBUNTU=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --help|-h) sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$arg" >&2; exit 2 ;;
  esac
done

stamp() { date '+%Y%m%d-%H%M%S' 2>/dev/null || date '+%s'; }
note() { printf '%s\n' "$*"; }

# Safety: never rm -rf a surprising path
case "$APP_DIR" in
  ""|"/"|"$HOME"|"${HOME}/") printf 'Refusing to operate on APP_DIR=%s\n' "$APP_DIR" >&2; exit 1 ;;
esac

# ── 1 · ~/.bashrc block ──────────────────────────────────────
BASHRC_FILE="$HOME/.bashrc"
if [ -f "$BASHRC_FILE" ] && grep -Fxq "$MARK_BEGIN" "$BASHRC_FILE"; then
  if [ "$DRY_RUN" = "1" ]; then
    note "[dry-run] would remove launcher block from $BASHRC_FILE"
  else
    cp -p "$BASHRC_FILE" "$BASHRC_FILE.pre-avid-uninstall-$(stamp)"
    tmp="$(mktemp)"
    awk -v b="$MARK_BEGIN" -v e="$MARK_END" '
      $0 == b {skip=1; next}
      $0 == e {skip=0; next}
      !skip {print}
    ' "$BASHRC_FILE" > "$tmp"
    cat "$tmp" > "$BASHRC_FILE"; rm -f "$tmp"
    note "[✓] Removed launcher block from ~/.bashrc (backup saved)."
  fi
else
  note "[i] No launcher block found in ~/.bashrc — nothing to do."
fi

# ── 2 · fish hook + symlink ──────────────────────────────────
FISH_CONF="$HOME/.config/fish/conf.d/avid-launcher.fish"
if [ -f "$FISH_CONF" ]; then
  [ "$DRY_RUN" = "1" ] && note "[dry-run] would remove $FISH_CONF" || rm -f "$FISH_CONF"
  note "[✓] Removed fish hook."
fi
for link in "${PREFIX:-}/bin/avid" "$HOME/.local/bin/avid"; do
  [ -n "$link" ] && [ -L "$link" ] || continue
  if [ "$(readlink "$link" 2>/dev/null || true)" = "$APP_DIR/bin/avid" ]; then
    [ "$DRY_RUN" = "1" ] && note "[dry-run] would remove symlink $link" || rm -f "$link"
    note "[✓] Removed symlink $link"
  fi
done

# ── 3 · app dir ──────────────────────────────────────────────
if [ -d "$APP_DIR" ]; then
  do_remove=0
  if [ "$PURGE" = "1" ]; then do_remove=1
  elif [ "$YES" = "1" ]; then do_remove=1
  elif [ "$DRY_RUN" = "0" ] && [ -t 0 ]; then
    printf 'Remove launcher files at %s ? [y/N]: ' "$APP_DIR"
    read -r ans || ans=""
    case "$ans" in y|Y|yes|YES) do_remove=1 ;; esac
  fi
  if [ "$do_remove" = "1" ]; then
    [ "$DRY_RUN" = "1" ] && note "[dry-run] would remove $APP_DIR" || { rm -rf "$APP_DIR"; note "[✓] Removed $APP_DIR"; }
  else
    note "[i] Kept $APP_DIR (use --purge to remove it)."
  fi
else
  note "[i] App dir $APP_DIR not found — already removed."
fi

# ── 4 · Ubuntu container (explicit opt-in only) ──────────────
if [ "$REMOVE_UBUNTU" = "1" ]; then
  if command -v proot-distro >/dev/null 2>&1; then
    printf 'Type REMOVE to delete the Ubuntu container: '
    read -r confirm || confirm=""
    if [ "$confirm" = "REMOVE" ]; then
      [ "$DRY_RUN" = "1" ] && note "[dry-run] proot-distro remove ubuntu" \
        || { proot-distro remove ubuntu; note "[✓] Ubuntu container removed."; }
    else
      note "[i] Ubuntu removal cancelled."
    fi
  else
    note "[i] proot-distro not found — nothing to remove."
  fi
fi

note ""
note "[✓] Uninstall complete. Restart Termux to take effect."
note "    Ubuntu is untouched unless --remove-ubuntu was given:"
note "      proot-distro remove ubuntu"
