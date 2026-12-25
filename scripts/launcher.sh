# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  scripts/launcher.sh · startup menu (SOURCED from ~/.bashrc)
#
#  Guards (all must pass, otherwise we return silently):
#    • interactive shells only     • shown once per session
#    • AK_NO_LAUNCHER=1 disables   • AK_STARTUP_MENU=0 in config
#
#  Improvements over the original launcher:
#    • your ~/.bashrc is never rewritten — a marked block is
#      inserted/removed by install.sh / uninstall.sh
#    • sessions run as CHILD processes (exiting fish/Ubuntu
#      returns to your normal Termux shell, not a dead session)
#    • optional countdown (AK_MENU_TIMEOUT) with any-key cancel
#    • arrow-key menu with numbered fallback
# ─────────────────────────────────────────────────────────────

case "$-" in *i*) : ;; *) return 0 2>/dev/null || exit 0 ;; esac
[ -n "${AK_NO_LAUNCHER:-}" ] && return 0 2>/dev/null || true
[ -n "${AK_LAUNCHER_SHOWN:-}" ] && return 0 2>/dev/null || true

AK_DIR="${AK_LAUNCHER_DIR:-${AK_DIR:-${AK_APP_DIR:-$HOME/.termux-kiya}}}"
export AK_DIR AK_LAUNCHER_SHOWN=1

# Load libraries (order matters: utils → config → ui → system/ubuntu/logos)
for _ak_lib in utils config ui system ubuntu logos; do
  # shellcheck disable=SC1090
  [ -f "$AK_DIR/lib/$_ak_lib.sh" ] && . "$AK_DIR/lib/$_ak_lib.sh"
done
unset _ak_lib

# Kiya in-menu assistant (v4.2.1) also needs the phone/voice/audit engines.
if ak_is_yes "${AK_KIYA_ASSISTANT_HOME:-1}"; then
  for _ak_lib in phone voice audit; do
    # shellcheck disable=SC1090
    [ -f "$AK_DIR/lib/$_ak_lib.sh" ] && . "$AK_DIR/lib/$_ak_lib.sh"
  done
  unset _ak_lib
fi

ak_is_yes "${AK_STARTUP_MENU:-1}" || return 0 2>/dev/null || true

if ak_is_yes "${AK_SET_PROMPT:-1}"; then
  export PS1='\[\033[1;36m\]kiya\[\033[0m\]:\[\033[1;34m\]\w\[\033[0m\]\$ '
fi

ak_launcher_open_termux() {
  # Android/Termux logo + its system specs, then enter the shell
  if declare -F ak_show_termux_splash >/dev/null 2>&1; then
    ak_show_termux_splash
  else
    ak_banner "TERMUX" "${AK_NAME} · fish/batman environment"; printf '\n'
  fi
  if ak_is_yes "${AK_AUTO_FISH_AFTER_TERMUX:-1}" && ak_has fish; then
    fish
  fi
}

ak_launcher_installer_menu() {
  while true; do
    if ! ak_select "$(ak_t 'Ubuntu Installer / Patcher' 'نصب‌کننده و پچ‌کننده‌ی اوبونتو')" \
        "Install Ubuntu" \
        "Install + patch (recommended)" \
        "Patch / repair only" \
        "Reinstall Ubuntu from zero" \
        "← Back"; then
      return 0
    fi
    case "$AK_SELECTED_INDEX" in
      0) ak_ubuntu_install ;;
      1) ak_ubuntu_install && ak_ubuntu_patch ;;
      2) ak_ubuntu_patch ;;
      3) ak_ubuntu_reinstall ;;
      4) return 0 ;;
    esac
    ak_ubuntu_installed && ak_ubuntu_info
    ak_pause
  done
}

# Kiya tasks voiced/typed while the CLASSIC startup menu is open (v4.2.1).
# Contract: 0 handled (stay in menu) · 3 leave to plain Termux.
ak_launcher_kiya_task() {
  local tool="${1:-opencode}" task="${2:-}" mode="${3:-confirm}" low=""
  task="$(ak_trim "$task")"
  [ -n "$task" ] || return 0
  low="$(printf '%s' "$task" | tr '[:upper:]' '[:lower:]')"
  if [ "${#task}" -le 60 ]; then
    case "$low" in
      exit|quit|q|termux|back) return 3 ;;
      menu|home|m)
        [ -x "$AK_DIR/bin/kiya" ] && "$AK_DIR/bin/kiya" menu || true
        return 0 ;;
      open\ ubuntu|run\ ubuntu)
        if ak_ubuntu_installed; then ak_ubuntu_shell; else ak_launcher_installer_menu; fi
        return 3 ;;
    esac
    case "$task" in
      خروج|برگرد|خداحافظ|ترمکس) return 3 ;;
      اوبونتو|ubuntu|*اوبونتو\ را\ باز*|*باز\ کن\ اوبونتو*)
        if ak_ubuntu_installed; then ak_ubuntu_shell; else ak_launcher_installer_menu; fi
        return 3 ;;
      منو|هوش\ مصنوعی|ابزارها|تست\ نفوذ|گوشی|ایجنت\ گوشی)
        [ -x "$AK_DIR/bin/kiya" ] && "$AK_DIR/bin/kiya" menu || true
        return 0 ;;
    esac
  fi
  ak_kiya_task_core "$tool" "$task" "$mode"
}

ak_launcher_main() {
  # AK_STARTUP_HUB=1 (config): open the full Kiya hub right away.
  # Exiting the hub lands back in the normal shell.
  if ak_is_yes "${AK_STARTUP_HUB:-0}" && [ -x "$AK_DIR/bin/kiya" ]; then
    "$AK_DIR/bin/kiya" menu || true
    return 0
  fi
  # First screen: Android/Termux + Ubuntu logos, status strip, then menu.
  # (Falls back to the classic banner screen if logos.sh is missing.)
  if declare -F ak_startup_screen >/dev/null 2>&1; then
    ak_startup_screen
  else
    ak_home_banner
  fi

  # Optional auto-start countdown (any key → menu)
  if [ "${AK_MENU_TIMEOUT:-0}" -gt 0 ] 2>/dev/null; then
    if ! ak_countdown "$AK_MENU_TIMEOUT"; then
      : # key pressed → fall through to menu
    else
      case "${AK_DEFAULT_ACTION:-termux}" in
        ubuntu) ak_ubuntu_installed && { ak_ubuntu_shell; return 0; } ;;
        plain)  return 0 ;;
        termux) ak_launcher_open_termux; return 0 ;;
      esac
    fi
  fi

  # Kiya Pro (v4.2.1): the assistant is ACTIVE INSIDE this classic menu —
  # say «Kiya» (or press t and type) at any time while it waits.
  if ak_is_yes "${AK_KIYA_ASSISTANT_HOME:-1}" && declare -F ak_kiya_task_core >/dev/null 2>&1; then
    AK_KIYA_TASK_HANDLER=ak_launcher_kiya_task
    AK_KIYA_TASK_TOOL=opencode
    AK_SELECT_KIYA=1
    export AK_KIYA_TASK_HANDLER AK_KIYA_TASK_TOOL AK_SELECT_KIYA
  fi

  # Kiya Pro (v4.3): on shell start, check the repo for a newer release,
  # show it, and ask (or auto-apply with AK_UPDATE_AUTO=1). Throttled.
  if ak_is_yes "${AK_UPDATE_CHECK:-1}" && [ -t 0 ]; then
    ak_update_startup_check 0 1 || true
  fi

  while true; do
    if ! ak_select "$(ak_t 'Choose your environment' 'محیط موردنظر را انتخاب کنید')" \
        "🐧  Termux" \
        "☣️  Ubuntu" \
        "⚙️  Ubuntu installer / patcher" \
        "🧰  Kiya Pro — full manager" \
        "🧰  ابزار های من — My Tools" \
        "🚪  Normal Termux (plain bash)"; then
      return 0   # q / EOF → plain bash
    fi
    case "$AK_SELECTED_INDEX" in
      0) ak_launcher_open_termux; return 0 ;;
      1)
        if ak_ubuntu_installed; then
          ak_ubuntu_shell; return 0
        else
          ak_warn "Ubuntu is not installed yet — opening the installer…"
          ak_launcher_installer_menu
        fi
        ;;
      2) ak_launcher_installer_menu ;;
      3)
        if [ -x "$AK_DIR/bin/kiya" ]; then
          "$AK_DIR/bin/kiya" menu || true
        else
          ak_err "Kiya Hub not found at $AK_DIR/bin/kiya — re-run install.sh"
          ak_pause
        fi
        ;;
      4)
        if [ -x "$AK_DIR/bin/kiya" ]; then
          "$AK_DIR/bin/kiya" mytools || true
        else
          ak_err "My Tools not found — re-run install.sh"
          ak_pause
        fi
        ;;
      5) return 0 ;;
    esac
  done
}

ak_launcher_main
