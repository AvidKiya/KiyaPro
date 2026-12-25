# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/utils.sh · logging, backups, small helpers
# ─────────────────────────────────────────────────────────────

[ -n "${AK_UTILS_LOADED:-}" ] && return 0 2>/dev/null || true
AK_UTILS_LOADED=1

ak_has() { command -v "$1" >/dev/null 2>&1; }

ak_is_yes() {
  case "${1:-}" in 1|true|TRUE|yes|YES|on|ON) return 0 ;; *) return 1 ;; esac
}

ak_bool() { # prints 1/0 for a config value
  if ak_is_yes "$1"; then printf '1\n'; else printf '0\n'; fi
}

ak_trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"; s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

ak_now() { date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || date; }
ak_stamp() { date '+%Y%m%d-%H%M%S' 2>/dev/null || date '+%s'; }

ak_log() {
  local level="${1:-INFO}"; shift || true
  local line
  line="[$(ak_now)] [$level] $*"
  if [ -n "${AK_LOG_DIR:-}" ]; then
    mkdir -p "$AK_LOG_DIR" 2>/dev/null || true
    printf '%s\n' "$line" >> "$AK_LOG_DIR/kiya.log" 2>/dev/null || true
  fi
  case "$level" in
    ERROR) printf '%s\n' "$line" >&2 ;;
    *)     printf '%s\n' "$line" ;;
  esac
}

# ak_backup_file FILE -> copies FILE to FILE.<tag>.<timestamp>, prints path
ak_backup_file() {
  local f="$1" tag="${2:-backup}" dst
  [ -f "$f" ] || return 0
  dst="${f}.${tag}.$(ak_stamp)"
  cp -p "$f" "$dst" 2>/dev/null || cp "$f" "$dst"
  printf '%s\n' "$dst"
}

# Free disk space (MiB) of $1 (default ~), 0 if unknown
ak_disk_free_mb() {
  local p="${1:-$HOME}" v
  v="$(df -Pm "$p" 2>/dev/null | awk 'NR==2{print $4}')"
  case "$v" in ''|*[!0-9]*) v=0 ;; esac
  printf '%s\n' "$v"
}

# Seconds remaining counter for the startup menu. Returns 1 if user typed.
# Uses a background reader so any keypress cancels the countdown.
ak_countdown() {
  local secs="$1" i key=""
  rm -f "${AK_DIR}/.countdown-key" 2>/dev/null || true
  [ "$secs" -le 0 ] 2>/dev/null && return 0
  [ -t 0 ] || return 0
  ( read -rsn1 -t "$secs" key >/dev/null 2>&1; printf '%s' "$key" > "${AK_DIR}/.countdown-key" 2>/dev/null ) &
  local bg=$!
  i="$secs"
  while [ "$i" -gt 0 ] && kill -0 "$bg" 2>/dev/null; do
    printf '\r%sStarting in %ss — press any key for menu…%s ' "$AK_C_DIM" "$i" "$AK_C_RESET"
    sleep 1; i=$((i - 1))
  done
  printf '\r%-58s\r' ''
  wait "$bg" 2>/dev/null || true
  [ -s "${AK_DIR}/.countdown-key" ] && return 1
  return 0
}

# ── Persian terminal display fix (v4.4) ───────────────────────
# Termux's terminal cannot shape Arabic-script text: Persian would
# render reversed and letter-by-letter. When the UI language is
# Persian, display strings are passed through scripts/fa_reshape.py
# (Unicode Presentation Forms-B, visual order) so menus read right.
# Disable on proper-bidi terminals with AK_FA_RESHAPE=0.
ak_fa_reshapable() {
  [ "${AK_UI_LANG:-fa}" = "fa" ] && ak_is_yes "${AK_FA_RESHAPE:-1}" \
    && ak_has python3 && [ -f "${AK_DIR:-}/scripts/fa_reshape.py" ]
}

ak_fa_display() { # TEXT -> display-correct TEXT (fast path for pure Latin)
  local _t="${1:-}"
  if ak_fa_reshapable; then
    case "$_t" in
      *ا*|*آ*|*ب*|*پ*|*ت*|*ث*|*ج*|*چ*|*ح*|*خ*|*د*|*ذ*|*ر*|*ز*|*ژ*|*س*|*ش*|*ص*|*ض*|*ط*|*ظ*|*ع*|*غ*|*ف*|*ق*|*ک*|*گ*|*ل*|*م*|*ن*|*ه*|*و*|*ی*|*ك*|*ي*|*ة*|*ؤ*|*ئ*|*ى*)
        printf '%s' "$_t" | python3 "$AK_DIR/scripts/fa_reshape.py" 2>/dev/null || printf '%s' "$_t"
        return 0
        ;;
    esac
  fi
  printf '%s' "$_t"
}

ak_fa_display_lines() { # stdin lines -> display lines (single python run)
  if ak_fa_reshapable; then
    python3 "$AK_DIR/scripts/fa_reshape.py" 2>/dev/null || cat
  else
    cat
  fi
}
