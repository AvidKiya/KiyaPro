# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/ui.sh · colours, banner, spinner, menus & prompts
# ─────────────────────────────────────────────────────────────
# Respects: NO_COLOR, TERM=dumb, non-tty stdout.
# No external dependencies (lolcat is optional and off by default).

[ -n "${AK_UI_LOADED:-}" ] && return 0 2>/dev/null || true
AK_UI_LOADED=1

AK_C_RESET="" AK_C_BOLD="" AK_C_DIM="" AK_C_RED="" AK_C_GREEN=""
AK_C_YELLOW="" AK_C_BLUE="" AK_C_CYAN="" AK_C_WHITE="" AK_C_ORANGE=""
AK_C_BG_BLUE=""

ak_ui_init() {
  local enable=1
  [ -n "${NO_COLOR:-}" ] && enable=0
  [ "${TERM:-}" = "dumb" ] && enable=0
  [ -t 1 ] || enable=0
  if [ "$enable" = "1" ]; then
    AK_C_RESET=$'\033[0m';      AK_C_BOLD=$'\033[1m';       AK_C_DIM=$'\033[2m'
    AK_C_RED=$'\033[31m';       AK_C_GREEN=$'\033[32m';     AK_C_YELLOW=$'\033[33m'
    AK_C_BLUE=$'\033[34m';      AK_C_CYAN=$'\033[36m'
    AK_C_WHITE=$'\033[37m'
    # shellcheck disable=SC2034 # used via ak_scheme_colour in lib/logos.sh
    AK_C_ORANGE=$'\033[38;5;208m'
    AK_C_BG_BLUE=$'\033[44m'
  fi
}
ak_ui_init

ak_cols() {
  local c
  c="$(tput cols 2>/dev/null || true)"
  case "$c" in ''|*[!0-9]*) c=80 ;; esac
  [ "$c" -lt 30 ] && c=30
  [ "$c" -gt 120 ] && c=120
  printf '%s\n' "$c"
}

# Vertical true-colour gradient over stdin.
# Usage: ak_gradient_rgb R1 G1 B1 R2 G2 B2   (top colour → bottom colour)
# Falls back to bold when the terminal is not true-colour, plain when not a TTY.
ak_gradient_rgb() {
  if [ -z "$AK_C_BOLD" ]; then cat; return 0; fi
  if [ "${COLORTERM:-}" != "truecolor" ]; then
    sed "s/.*/${AK_C_BOLD}&${AK_C_RESET}/"; return 0
  fi
  awk -v r1="$1" -v g1="$2" -v b1="$3" -v r2="$4" -v g2="$5" -v b2="$6" '
    { lines[++n]=$0 }
    END {
      for (i=1; i<=n; i++) {
        t = (n>1) ? (i-1)/(n-1) : 0
        printf "\033[1;38;2;%d;%d;%dm%s\033[0m\n", \
          r1+(r2-r1)*t, g1+(g2-g1)*t, b1+(b2-b1)*t, lines[i]
      }
    }'
}

# Colourise stdin: native true-colour gradient (default) > lolcat > plain.
ak_colorize() {
  if [ "${AK_USE_LOLCAT:-0}" = "1" ] && command -v lolcat >/dev/null 2>&1 && [ -n "$AK_C_BOLD" ]; then
    lolcat
  elif [ "${AK_GRADIENT:-1}" = "1" ] && [ -n "$AK_C_BOLD" ]; then
    ak_gradient_rgb 124 58 237 6 182 212
  elif [ -n "$AK_C_BOLD" ]; then
    sed "s/.*/${AK_C_BOLD}&${AK_C_RESET}/"
  else
    cat
  fi
}

ak_hr() {
  local ch="${1:-─}" w; w="$(ak_cols)"
  printf '%s' "$ch" | awk -v n="$w" '{s=""; for(i=0;i<n;i++) s=s $0; print s}'
}

# Unicode-aware character count (works in C and UTF-8 locales):
# counts leading bytes only, skipping UTF-8 continuation bytes.
ak_text_len() {
  local s="$1" i b n=${#1} c=0
  for ((i = 0; i < n; i++)); do
    printf -v b '%d' "'${s:i:1}" 2>/dev/null || b=0
    if [ "$b" -lt 128 ] || [ "$b" -ge 192 ]; then c=$((c + 1)); fi
  done
  printf '%s' "$c"
}

# ak_truncate TEXT MAXCHARS — unicode-aware, adds … when cut
ak_truncate() {
  local s="$1" max="$2" i b n=${#1} c=0 out=""
  [ "$(ak_text_len "$s")" -le "$max" ] && { printf '%s' "$s"; return 0; }
  for ((i = 0; i < n && c < max - 1; i++)); do
    printf -v b '%d' "'${s:i:1}" 2>/dev/null || b=0
    out+="${s:i:1}"
    if [ "$b" -lt 128 ] || [ "$b" -ge 192 ]; then c=$((c + 1)); fi
  done
  printf '%s…' "$out"
}

# ak_pad_right TEXT WIDTH  (unicode-aware)
ak_pad_right() {
  local s="$1" w="$2" len
  len="$(ak_text_len "$s")"
  printf '%s' "$s"
  [ "$len" -lt "$w" ] && printf '%*s' $((w - len)) ''
}

# Responsive boxed banner. $1=title $2=subtitle
ak_banner() {
  local title="${1:-KIYA PRO}" sub="${2:-Termux • Ubuntu • AI}"
  local cols box inner indent pad
  cols="$(ak_cols)"
  if [ "$cols" -ge 64 ]; then box=$((cols - 4)); else box=$((cols - 2)); fi
  [ "$box" -gt 72 ] && box=72
  inner=$((box - 2))
  indent=$(( (cols - box) / 2 ))
  [ "$indent" -lt 0 ] && indent=0
  pad="$(printf '%*s' "$indent" '')"
  title="$(ak_truncate "$title" $((inner - 3)))"
  sub="$(ak_truncate "$sub" $((inner - 3)))"
  title="$(ak_fa_display "$title")"
  sub="$(ak_fa_display "$sub")"
  {
    printf '%s╔%s╗\n' "$pad" "$(printf '═%.0s' $(seq 1 "$inner"))"
    printf '%s║ %s║\n' "$pad" "$(ak_pad_right "  ${title}" $((inner - 1)))"
    printf '%s║ %s║\n' "$pad" "$(ak_pad_right "  ${sub}" $((inner - 1)))"
    printf '%s╚%s╝\n' "$pad" "$(printf '═%.0s' $(seq 1 "$inner"))"
  } | ak_colorize
}

ak_info()  { printf '%s[i]%s %s\n' "$AK_C_BLUE"   "$AK_C_RESET" "$(ak_fa_display "$*")"; }
ak_ok()    { printf '%s[✓]%s %s\n' "$AK_C_GREEN"  "$AK_C_RESET" "$(ak_fa_display "$*")"; }
ak_warn()  { printf '%s[!]%s %s\n' "$AK_C_YELLOW" "$AK_C_RESET" "$(ak_fa_display "$*")"; }
ak_err()   { printf '%s[x]%s %s\n' "$AK_C_RED"    "$AK_C_RESET" "$(ak_fa_display "$*")" >&2; }
ak_step()  { printf '%s▶ %s%s\n' "$AK_C_CYAN" "$(ak_fa_display "$*")" "$AK_C_RESET"; }

ak_pause() {
  [ -t 0 ] || return 0
  printf '\n%sPress Enter to continue...%s' "$AK_C_DIM" "$AK_C_RESET"
  read -r _ak_dummy || true
  printf '\n'
}

# ak_yes "Question [y/N]"  -> 0 = yes
ak_yes() {
  local q="$1" ans=""
  printf '%s %s ' "$q" "[y/N]"
  read -r ans || return 1
  case "$ans" in y|Y|yes|YES|Yes) return 0 ;; *) return 1 ;; esac
}

# In-place spinner while $1 (PID) runs. Output of the job goes to $2 (logfile).
ak_spinner() {
  local pid="$1" msg="${2:-Working}" frames='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏' i=0 frame
  [ -t 1 ] || { wait "$pid" 2>/dev/null; return $?; }
  printf '\033[?25l'
  while kill -0 "$pid" 2>/dev/null; do
    frame=$(printf '%s' "$frames" | cut -c$((i % 10 + 1)))
    printf '\r%s%s %s...%s ' "$AK_C_CYAN" "$frame" "$msg" "$AK_C_RESET"
    i=$((i + 1)); sleep 0.1
  done
  printf '\r\033[?25h%-60s\r' ''
  wait "$pid" 2>/dev/null
}

# ── Interactive selector ─────────────────────────────────────
# Usage:  ak_select "Title" "opt1" "opt2" ...
# Result: AK_SELECTED_INDEX (0-based), AK_SELECTED_VALUE
# Keys: ↑/↓ or k/j, Enter, q = cancel (exit 1), 1-9 = jump.
# Falls back to a numbered list when stdin/stdout is not a TTY.
AK_SELECTED_INDEX=0
AK_SELECTED_VALUE=""

ak_select() {
  local title="$1"; shift
  local -a opts=("$@")
  local n=${#opts[@]} i sel=0 key rest ksrc=0 ktask=""
  AK_SELECTED_INDEX=0; AK_SELECTED_VALUE=""
  [ "$n" -eq 0 ] && return 1

  # Persian display fix (v4.4): reshape title/options ONCE per menu.
  local dtitle="$title"
  local -a dopts=()
  if ak_fa_reshapable; then
    local _rshaped="" _ridx=0
    local -a _rlines=()
    _rshaped="$( { printf '%s\n' "$title"; printf '%s\n' "${opts[@]}"; } | ak_fa_display_lines 2>/dev/null )" || _rshaped=""
    if [ -n "$_rshaped" ]; then
      mapfile -t _rlines <<< "$_rshaped"
      dtitle="${_rlines[0]:-}"
      _ridx=1
      while [ "$_ridx" -lt "${#_rlines[@]}" ]; do dopts+=("${_rlines[$_ridx]}"); _ridx=$((_ridx + 1)); done
    fi
  fi
  [ "${#dopts[@]}" -eq "$n" ] || dopts=("${opts[@]}")
  AK_SELECT_HINT_DISPLAY="$(ak_fa_display '🎙️ بگو Kiya یا t=تایپ دستور')"

  if [ "${AK_ARROW_MENU:-1}" != "1" ] || [ ! -t 0 ] || [ ! -t 1 ] || [ "${TERM:-}" = "dumb" ]; then
    ak_select_numbered "$dtitle" "${dopts[@]}" && AK_SELECTED_VALUE="${opts[$AK_SELECTED_INDEX]}"
    return $?
  fi

  printf '\033[?25l'
  ak_select_draw "$dtitle" "$sel" "${dopts[@]}"
  while true; do
    ksrc=0; key=""
    IFS= read -rsn1 -t 1 key || ksrc=$?
    if [ "$ksrc" -gt 128 ]; then
      # 1s window elapsed with no key — Kiya Pro may be listening right
      # here inside the menu (v4.2.1). Scan once, then keep waiting.
      if declare -F ak_kiya_select_scan >/dev/null 2>&1; then
        ksrc=0; ak_kiya_select_scan 2>/dev/null || ksrc=$?
        case "$ksrc" in
          3) printf '\033[?25h'; return 1 ;;
          0) printf '\033[?25l'; ak_select_redraw "$dtitle" "$sel" "${dopts[@]}" ;;
        esac
      fi
      continue
    fi
    [ "$ksrc" = "0" ] || { printf '\033[?25h'; return 1; }
    case "$key" in
      $'\n'|$'\r'|'')
        printf '\033[?25h'
        AK_SELECTED_INDEX=$sel; AK_SELECTED_VALUE="${opts[$sel]}"; return 0 ;;
      'q'|'Q')
        printf '\033[?25h'; return 1 ;;
      't'|'T')
        if [ "${AK_SELECT_KIYA:-0}" = "1" ] && declare -F "${AK_KIYA_TASK_HANDLER:-}" >/dev/null 2>&1; then
          printf '\033[?25h\n✍️ Kiya — دستور را تایپ کنید: '
          IFS= read -r ktask || { printf '\033[?25h'; return 1; }
          ksrc=0
          "$AK_KIYA_TASK_HANDLER" "${AK_KIYA_TASK_TOOL:-opencode}" "$ktask" confirm || ksrc=$?
          [ "$ksrc" = "3" ] && { printf '\033[?25h'; return 1; }
          printf '\033[?25l'
          ak_select_redraw "$dtitle" "$sel" "${dopts[@]}"
        fi
        ;;
      'k') sel=$(( (sel - 1 + n) % n )); ak_select_redraw "$dtitle" "$sel" "${dopts[@]}" ;;
      'j') sel=$(( (sel + 1) % n ));     ak_select_redraw "$dtitle" "$sel" "${dopts[@]}" ;;
      $'\033')
        IFS= read -rsn2 -t 0.05 rest || rest=""
        case "$rest" in
          '[A') sel=$(( (sel - 1 + n) % n )) ;;
          '[B') sel=$(( (sel + 1) % n )) ;;
          *) continue ;;
        esac
        ak_select_redraw "$dtitle" "$sel" "${dopts[@]}" ;;
      [1-9])
        if [ "$key" -le "$n" ]; then sel=$((key - 1)); ak_select_redraw "$dtitle" "$sel" "${dopts[@]}"; fi ;;
    esac
  done
}

ak_select_draw() {
  local title="$1"; local sel="$2"; shift 2
  local i=0 opt
  [ -n "$title" ] && printf '%s%s%s\n' "$AK_C_BOLD" "$title" "$AK_C_RESET"
  for opt in "$@"; do
    if [ "$i" = "$sel" ]; then
      printf ' %s▸ %s%s\033[K\n' "$AK_C_BG_BLUE$AK_C_WHITE$AK_C_BOLD" "$opt" "$AK_C_RESET"
    else
      printf '  %s%s\033[K\n' "$AK_C_DIM" "$opt$AK_C_RESET"
    fi
    i=$((i + 1))
  done
  if [ "${AK_SELECT_KIYA:-0}" = "1" ]; then
    printf '%s↑↓ move · Enter select · q quit · %s%s\n' "$AK_C_DIM" "${AK_SELECT_HINT_DISPLAY:-🎙️ بگو Kiya یا t=تایپ دستور}" "$AK_C_RESET"
  else
    printf '%s↑↓ move · Enter select · q quit%s\n' "$AK_C_DIM" "$AK_C_RESET"
  fi
}

ak_select_redraw() {
  local title="$1"; local sel="$2"; shift 2
  local lines=$(( ${#} + 2 ))
  [ -n "$title" ] && lines=$((lines + 1))
  printf '\033[%dF' "$lines"
  ak_select_draw "$title" "$sel" "$@"
}

ak_select_numbered() {
  local title="$1"; shift
  local -a opts=("$@")
  local i=1 opt choice
  [ -n "$title" ] && printf '\n%s%s%s\n' "$AK_C_BOLD" "$title" "$AK_C_RESET"
  for opt in "${opts[@]}"; do
    printf '  %s%d.%s %s\n' "$AK_C_CYAN" "$i" "$AK_C_RESET" "$opt"
    i=$((i + 1))
  done
  printf '\nChoose [1-%d, q=quit]: ' "${#opts[@]}"
  read -r choice || return 1
  case "$choice" in
    q|Q|'') return 1 ;;
    *[!0-9]*) ak_err "Invalid choice: $choice"; return 1 ;;
  esac
  if [ "$choice" -lt 1 ] || [ "$choice" -gt "${#opts[@]}" ]; then
    ak_err "Out of range: $choice"; return 1
  fi
  # shellcheck disable=SC2034  # read by callers via ak_select contract
  AK_SELECTED_INDEX=$((choice - 1))
  # shellcheck disable=SC2034
  AK_SELECTED_VALUE="${opts[$((choice - 1))]}"
  return 0
}
