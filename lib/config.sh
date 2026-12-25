# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/config.sh · defaults + user config (~/.termux-kiya/config)
# ─────────────────────────────────────────────────────────────

[ -n "${AK_CONFIG_LOADED:-}" ] && return 0 2>/dev/null || true
AK_CONFIG_LOADED=1

AK_DIR="${AK_DIR:-${AK_APP_DIR:-$HOME/.termux-kiya}}"
AK_APP_DIR="$AK_DIR"
export AK_DIR AK_APP_DIR
AK_CONFIG="${AK_CONFIG:-$AK_DIR/config}"
AK_LOG_DIR="${AK_LOG_DIR:-$AK_DIR/logs}"

# ── Defaults (override in $AK_CONFIG) ────────────────────────
AK_NAME="${AK_NAME:-Kiya Pro}"
AK_VERSION="${AK_VERSION:-4.4.11}"
AK_UI_LANG="${AK_UI_LANG:-fa}"               # en | fa
AK_UBUNTU_DISTRO="${AK_UBUNTU_DISTRO:-ubuntu}"
AK_WTTR_LOCATION="${AK_WTTR_LOCATION:-36.46,52.86}"
AK_SHOW_WEATHER="${AK_SHOW_WEATHER:-0}"
AK_MENU_TIMEOUT="${AK_MENU_TIMEOUT:-0}"       # secs before default action (0 = wait)
AK_DEFAULT_ACTION="${AK_DEFAULT_ACTION:-termux}"
AK_ARROW_MENU="${AK_ARROW_MENU:-1}"
AK_GRADIENT="${AK_GRADIENT:-1}"
AK_USE_LOLCAT="${AK_USE_LOLCAT:-0}"
AK_SHOW_SYSTEM_INFO="${AK_SHOW_SYSTEM_INFO:-1}"
AK_AUTO_FISH_AFTER_TERMUX="${AK_AUTO_FISH_AFTER_TERMUX:-1}"
AK_AUTO_FISH_AFTER_UBUNTU="${AK_AUTO_FISH_AFTER_UBUNTU:-1}"
AK_INSTALL_FISH_OMF="${AK_INSTALL_FISH_OMF:-1}"
AK_INSTALL_MIMO="${AK_INSTALL_MIMO:-1}"
AK_INSTALL_OPENCODE="${AK_INSTALL_OPENCODE:-0}"
AK_INSTALL_CLAUDE="${AK_INSTALL_CLAUDE:-0}"
AK_INSTALL_CODEX="${AK_INSTALL_CODEX:-0}"        # OpenAI GPT Codex CLI
AK_INSTALL_GEMINI="${AK_INSTALL_GEMINI:-0}"
AK_INSTALL_AIDER="${AK_INSTALL_AIDER:-0}"
AK_INSTALL_QWEN="${AK_INSTALL_QWEN:-0}"
AK_INSTALL_COPILOT="${AK_INSTALL_COPILOT:-0}"    # GitHub Copilot CLI
AK_SHOW_SPLASH="${AK_SHOW_SPLASH:-1}"            # logo+specs splash on Termux/Ubuntu entry
AK_SPLASH_PAUSE="${AK_SPLASH_PAUSE:-0}"          # 1 = wait for Enter after splash
AK_BIND_TERMUX_HOME="${AK_BIND_TERMUX_HOME:-0}"   # bind ~/ into Ubuntu at /root/termux-home
AK_WEB_HOST="${AK_WEB_HOST:-127.0.0.1}"
AK_WEB_PORT="${AK_WEB_PORT:-8765}"
# AI provider API server (`kiya api`) — CLI-to-API on this phone
AK_API_HOST="${AK_API_HOST:-127.0.0.1}"
AK_API_PORT="${AK_API_PORT:-8766}"
AK_API_TOKEN="${AK_API_TOKEN:-}"
AK_API_TIMEOUT="${AK_API_TIMEOUT:-300}"
AK_PHONE_CONFIRM="${AK_PHONE_CONFIRM:-0}"
# Agent safety (v4): readonly blocks mutating actions; confirm modes
AK_PHONE_READONLY="${AK_PHONE_READONLY:-0}"     # 1 = agent may only read/report
AK_CONFIRM_MODE="${AK_CONFIRM_MODE:-ask}"       # ask | pin | fingerprint
AK_AGENT_PIN_SHA256="${AK_AGENT_PIN_SHA256:-}"  # sha256 of your agent PIN (printf %s PIN | sha256sum)
AK_VOICE_HANDSFREE="${AK_VOICE_HANDSFREE:-1}"    # 1 = confirm phone actions by voice (بله/yes)
AK_VOICE_WAKEWORD="${AK_VOICE_WAKEWORD:-Kiya}"  # wake word for `kiya voice wake` + the Kiya assistant home
AK_KIYA_ASSISTANT_HOME="${AK_KIYA_ASSISTANT_HOME:-1}" # 1 = Kiya listens INSIDE the classic menus (say Kiya)
AK_FA_RESHAPE="${AK_FA_RESHAPE:-1}"            # 1 = fix Persian display in Termux (presentation forms, v4.4)
AK_UPDATE_CHECK="${AK_UPDATE_CHECK:-1}"        # check the repo for a newer release on Termux start
AK_UPDATE_AUTO="${AK_UPDATE_AUTO:-0}"         # 1 = update automatically (no question); 0 = ask first
AK_UPDATE_INTERVAL_H="${AK_UPDATE_INTERVAL_H:-24}" # hours between automatic update checks
AK_REPO_URL="${AK_REPO_URL:-https://raw.githubusercontent.com/AvidKiya/KiyaPro/main}" # project repo (raw, ends with branch)
AK_RISH_PATH="${AK_RISH_PATH:-}"                # path to rish (Shizuku client) if not in ~/rish
# Voice agent (`kiya voice`, phone menu) — STT/TTS on Termux side
AK_VOICE_LANG="${AK_VOICE_LANG:-fa}"            # fa | en | auto
AK_VOICE_SECONDS="${AK_VOICE_SECONDS:-6}"       # mic recording length
AK_VOICE_TTS_LANG="${AK_VOICE_TTS_LANG:-fa-IR}"  # speech output language
AK_SET_PROMPT="${AK_SET_PROMPT:-1}"
AK_STARTUP_MENU="${AK_STARTUP_MENU:-1}"         # 0 = never show menu on shell start
AK_STARTUP_HUB="${AK_STARTUP_HUB:-0}"           # 1 = open full hub instead of classic menu at shell start
AK_CLEAR_SCREEN="${AK_CLEAR_SCREEN:-1}"

# ── Load user config ─────────────────────────────────────────
if [ -f "$AK_CONFIG" ]; then
  # shellcheck disable=SC1090
  . "$AK_CONFIG" 2>/dev/null || true
fi

# Normalise booleans + validate numbers (requires lib/utils.sh first)
_ak_normalize() {
  local _v
  _v="$(ak_bool "${!1:-0}")"
  printf -v "$1" '%s' "$_v"
}
for _akv in AK_SHOW_WEATHER AK_ARROW_MENU AK_GRADIENT AK_USE_LOLCAT \
            AK_SHOW_SYSTEM_INFO AK_AUTO_FISH_AFTER_TERMUX AK_AUTO_FISH_AFTER_UBUNTU \
            AK_INSTALL_FISH_OMF AK_INSTALL_MIMO AK_INSTALL_OPENCODE AK_INSTALL_CLAUDE \
            AK_INSTALL_CODEX AK_INSTALL_GEMINI AK_INSTALL_AIDER AK_INSTALL_QWEN \
            AK_INSTALL_COPILOT AK_SHOW_SPLASH AK_SPLASH_PAUSE AK_PHONE_CONFIRM AK_PHONE_READONLY AK_VOICE_HANDSFREE \
            AK_BIND_TERMUX_HOME AK_SET_PROMPT AK_STARTUP_MENU AK_STARTUP_HUB AK_CLEAR_SCREEN AK_KIYA_ASSISTANT_HOME AK_UPDATE_CHECK AK_UPDATE_AUTO AK_FA_RESHAPE; do
  _ak_normalize "$_akv"
done
unset _akv

case "${AK_MENU_TIMEOUT:-0}" in ''|*[!0-9]*) AK_MENU_TIMEOUT=0 ;; esac
case "${AK_WEB_PORT:-8765}" in ''|*[!0-9]*) AK_WEB_PORT=8765 ;; esac
case "${AK_API_PORT:-8766}" in ''|*[!0-9]*) AK_API_PORT=8766 ;; esac
case "${AK_API_TIMEOUT:-300}" in ''|*[!0-9]*) AK_API_TIMEOUT=300 ;; esac
case "${AK_VOICE_SECONDS:-6}" in ''|*[!0-9]*) AK_VOICE_SECONDS=6 ;; esac
case "${AK_UI_LANG:-fa}" in fa|en) ;; *) AK_UI_LANG=fa ;; esac
case "${AK_CONFIRM_MODE:-ask}" in ask|pin|fingerprint) ;; *) AK_CONFIRM_MODE=ask ;; esac
case "${AK_UPDATE_INTERVAL_H:-24}" in ''|*[!0-9]*) AK_UPDATE_INTERVAL_H=24 ;; esac
case "${AK_VOICE_WAKEWORD:-Kiya}" in ''|*[!A-Za-z0-9_-]*) AK_VOICE_WAKEWORD=Kiya ;; esac

# Bilingual helper: ak_t "English text" "متن فارسی"
ak_t() {
  if [ "${AK_UI_LANG:-fa}" = "fa" ]; then printf '%s' "$2"; else printf '%s' "$1"; fi
}

ak_config_path() { printf '%s\n' "$AK_CONFIG"; }
