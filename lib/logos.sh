# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/logos.sh · neofetch-style logos + system specs
#
#  Layout (like the classic screenfetch/neofetch screenshots):
#    [ BIG LOGO ]   OS: Android 12
#                   Device: … (…)
#                   Kernel: …        ← specs right of the logo
#                   RAM: … / …
#                   ████ palette ████
#
#  Startup screen : Android/Termux + Ubuntu blocks side by side
#                   (stacked on narrow terminals), then the menu.
#  Splash screens : entering Termux/Ubuntu shows that system's
#                   big logo + full specs first.
#
#  Artwork is stored as bitmaps where '.' = empty cell, so
#  trailing spaces survive heredocs. Spec lines are "Label: value"
#  and the label is coloured by the renderers below.
# ─────────────────────────────────────────────────────────────

[ -n "${AK_LOGOS_LOADED:-}" ] && return 0 2>/dev/null || true
AK_LOGOS_LOADED=1

# ── Artwork ──────────────────────────────────────────────────
# Big Android robot (fetch/splash, ~16 rows)
ak_logo_android_art() {
  cat <<'EOF' | sed 's/\./ /g'
....\......../.....
.....\....../......
.......█████████...
.....███████████...
.....██..███..██...
.....███████████...
....█████████████..
...███████████████.
...██.███████████.██
...██.███████████.██
...██.███████████.██
....█████████████..
.....███████████...
.....███.....███...
.....███.....███...
.....███.....███...
EOF
}

# Big Ubuntu Circle of Friends (fetch/splash, 15 rows)
ak_logo_ubuntu_art() {
  cat <<'EOF' | sed 's/\./ /g'
........●.███████.●........
......███████.███████......
....████...........████....
...███...............███...
.●██...................██●.
.███.........●.........███.
.██.....................██.
.██.....................██.
.██.....................██.
.███.....●.......●.....███.
.●██...................██●.
...███...............███...
....████...........████....
......███████.███████......
........●.███████.●........
EOF
}

# Small Android robot (compact/dual layouts, 11 rows)
ak_logo_android_art_small() {
  cat <<'EOF' | sed 's/\./ /g'
....\.........../.....
.....\.._____../......
......██████████......
....██████████████....
...██▓▓▓▓▓▓▓▓▓▓▓▓██...
...██  ▓▓▓▓▓▓  ▓▓██...
...██▓▓▓▓▓▓▓▓▓▓▓▓██...
..▀████████████████...
..█▀..████████..▀█...
..█▀..████████..▀█...
.....███....███......
EOF
}

# Small Ubuntu Circle of Friends (compact layouts, 11 rows)
ak_logo_ubuntu_art_small() {
  cat <<'EOF' | sed 's/\./ /g'
.......●███████●.......
....███.........███....
...██.............██...
.●█.................█●.
.██........●........██.
.██.................██.
.██.....●.....●.....██.
.●█.................█●.
...██.............██...
....███.........███....
.......●███████●.......
EOF
}

# ── Colour helpers ───────────────────────────────────────────
ak_gradient_scheme() { # SCHEME: green|orange|brand
  case "$1" in
    green)  ak_gradient_rgb 61 220 132 14 110 58 ;;
    orange) ak_gradient_rgb 255 176 66 221 72 20 ;;
    *)      ak_gradient_rgb 124 58 237 6 182 212 ;;
  esac
}

ak_scheme_colour() { # SCHEME -> ANSI colour (bold applied by caller)
  case "$1" in
    green)  printf '%s' "$AK_C_GREEN" ;;
    orange) printf '%s' "$AK_C_ORANGE" ;;
    *)      printf '%s' "$AK_C_CYAN" ;;
  esac
}

# Colourise one "Label: value" spec line
ak_spec_colored() {
  local scheme="$1" line="$2" c=""
  c="$(ak_scheme_colour "$scheme")"
  case "$line" in
    *:*)
      local label="${line%%:*}" rest="${line#*:}"
      rest="${rest# }"
      printf '%s%s%s:%s %s' "$AK_C_BOLD" "$c" "$label" "$AK_C_RESET" "$rest" ;;
    *) printf '%s' "$line" ;;
  esac
}

# Neofetch colour palette: two rows of colour blocks
ak_color_palette() {
  if [ -z "$AK_C_BOLD" ]; then
    printf '█%.0s' $(seq 1 24); printf '\n'
    printf '█%.0s' $(seq 1 24); printf '\n'
    return 0
  fi
  local c
  for c in 30 31 32 33 34 35 36 37; do printf '\033[%sm███' "$c"; done
  printf '\033[0m\n'
  for c in 90 91 92 93 94 95 96 97; do printf '\033[%sm███' "$c"; done
  printf '\033[0m\n'
}

# ── Spec lines ───────────────────────────────────────────────
ak_termux_spec_lines() {
  local dev code bat
  dev="$(ak_device_model)"; code="$(ak_device_code)"
  if [ -n "$code" ] && [ "$code" != "$dev" ]; then dev="$dev ($code)"; fi
  printf 'OS: %s\n' "$(ak_android_release)"
  printf 'Device: %s\n' "$dev"
  printf 'ROM: %s\n' "$(ak_build_id)"
  printf 'Baseband: %s\n' "$(ak_baseband)"
  printf 'Kernel: %s Linux %s\n' "$(uname -m 2>/dev/null)" "$(uname -r 2>/dev/null)"
  printf 'Uptime: %s\n' "$(ak_uptime)"
  printf 'CPU: %s\n' "$(ak_soc_model)"
  printf 'GPU: %s\n' "$(ak_gpu_model)"
  printf 'RAM: %s / %s\n' "$(ak_used_ram)" "$(ak_total_ram)"
  bat="$(ak_battery_pct)"; [ -n "$bat" ] && printf 'Battery: %s%%\n' "$bat"
  printf 'Shell: %s\n' "$(ak_shell_descr)"
}

ak_termux_spec_lines_compact() {
  local dev code
  dev="$(ak_device_model)"; code="$(ak_device_code)"
  if [ -n "$code" ] && [ "$code" != "$dev" ]; then dev="$dev ($code)"; fi
  printf 'OS: %s\n' "$(ak_android_release)"
  printf 'Device: %s\n' "$dev"
  printf 'Kernel: %s\n' "$(uname -r 2>/dev/null)"
  printf 'CPU: %s\n' "$(ak_soc_model)"
  printf 'RAM: %s / %s\n' "$(ak_used_ram)" "$(ak_total_ram)"
  printf 'Shell: %s\n' "$(ak_shell_descr)"
}

ak_ubuntu_spec_lines_compact() {
  if declare -F ak_ubuntu_installed >/dev/null 2>&1 && ak_ubuntu_installed; then
    local osname=""; osname="$(ak_ubuntu_os_name 2>/dev/null)"
    printf 'OS: %s\n' "${osname:-Ubuntu ($AK_UBUNTU_DISTRO)}"
    printf 'Status: installed ✓ · %s\n' "$(ak_ubuntu_size)"
    printf 'Kernel: %s\n' "$(uname -r 2>/dev/null)"
    printf 'AI CLI: %s/8 installed\n' "$(ak_ai_installed_count 2>/dev/null || echo 0)"
    printf 'Memory: %s\n' "$(ak_total_ram 2>/dev/null)"
  else
    printf 'OS: Ubuntu (%s)\n' "${AK_UBUNTU_DISTRO:-ubuntu}"
    printf 'Status: not installed\n'
    printf 'AI CLI: 0/8 installed\n'
    printf 'Hint: menu option 3\n'
  fi
}

# ── Neofetch renderer ────────────────────────────────────────
# ak_fetch_block SCHEME SPEC_WIDTH SPECS_TEXT   (art on stdin)
#   SPEC_WIDTH >0 : fixed spec column width
#   SPEC_WIDTH =0 : auto (terminal width)
#   SPEC_WIDTH <0 : total block width = -SPEC_WIDTH
# Every output line has the same visual width (art + 3 + spec_w),
# which makes side-by-side zipping pixel-aligned.
ak_fetch_block() {
  local scheme="$1" spec_w="${2:-0}" specs_text="${3:-}"
  local -a art=() specs=() grad=() plain=()
  local line="" l="" n=0 art_w=0
  while IFS= read -r line || [ -n "$line" ]; do art+=("$line"); done
  if [ -n "$specs_text" ]; then mapfile -t specs <<< "$specs_text"; fi
  for l in "${art[@]}"; do
    n="$(ak_text_len "$l")"; [ "$n" -gt "$art_w" ] && art_w=$n
  done
  local cols; cols="$(ak_cols)"
  if [ "$spec_w" -lt 0 ]; then
    spec_w=$(((-spec_w) - art_w - 3))
  elif [ "$spec_w" -eq 0 ]; then
    spec_w=$((cols - art_w - 5))
  fi
  [ "$spec_w" -gt 72 ] && spec_w=72
  [ "$spec_w" -lt 14 ] && spec_w=14

  local padn
  for l in "${art[@]}"; do
    padn=$((art_w - $(ak_text_len "$l"))); [ "$padn" -lt 0 ] && padn=0
    plain+=("$l$(printf '%*s' "$padn" '')")
  done
  if [ "${#plain[@]}" -gt 0 ]; then
    mapfile -t grad < <(printf '%s\n' "${plain[@]}" | ak_gradient_scheme "$scheme")
  fi

  local rows=${#grad[@]} i
  [ "${#specs[@]}" -gt "$rows" ] && rows=${#specs[@]}
  for ((i = 0; i < rows; i++)); do
    local artpart="${grad[$i]:-}" truncated="" slen=0 spad=0 specpart=""
    if [ -z "${grad[$i]:-}" ]; then printf -v artpart '%*s' "$art_w" ''; fi
    truncated="$(ak_truncate "${specs[$i]:-}" "$spec_w")"
    slen="$(ak_text_len "$truncated")"
    spad=$((spec_w - slen)); [ "$spad" -lt 0 ] && spad=0
    if [ -n "$truncated" ]; then specpart="$(ak_spec_colored "$scheme" "$truncated")"; fi
    printf '%s   %s%*s\n' "$artpart" "$specpart" "$spad" ''
  done
}

# Centred logo + title + specs-under block (compact dual layout).
# ak_centered_logo_block SCHEME TITLE SUBTITLE SPECS BLOCK_W (art stdin)
ak_centered_logo_block() {
  local scheme="$1" title="$2" sub="$3" specs_text="${4:-}" block_w="$5"
  local -a art=() specs=() grad=() plain=()
  local line="" l="" n=0 art_w=0
  while IFS= read -r line || [ -n "$line" ]; do art+=("$line"); done
  if [ -n "$specs_text" ]; then mapfile -t specs <<< "$specs_text"; fi
  for l in "${art[@]}"; do
    n="$(ak_text_len "$l")"; [ "$n" -gt "$art_w" ] && art_w=$n
  done
  [ "$block_w" -lt $((art_w + 2)) ] && block_w=$((art_w + 2))
  local base=$(((block_w - art_w) / 2)); [ "$base" -lt 0 ] && base=0
  local trail=$((block_w - base - art_w)); [ "$trail" -lt 0 ] && trail=0
  local padn
  for l in "${art[@]}"; do
    padn=$((art_w - $(ak_text_len "$l"))); [ "$padn" -lt 0 ] && padn=0
    plain+=("$l$(printf '%*s' "$padn" '')")
  done
  if [ "${#plain[@]}" -gt 0 ]; then
    mapfile -t grad < <(printf '%s\n' "${plain[@]}" | ak_gradient_scheme "$scheme")
  fi
  local i
  for ((i = 0; i < ${#grad[@]}; i++)); do
    printf '%*s%s%*s\n' "$base" '' "${grad[$i]}" "$trail" ''
  done
  # title (centred, scheme colour)
  local c tlen lpad rpad
  c="$(ak_scheme_colour "$scheme")"
  tlen="$(ak_text_len "$title")"
  lpad=$(((block_w - tlen) / 2)); [ "$lpad" -lt 0 ] && lpad=0
  rpad=$((block_w - lpad - tlen)); [ "$rpad" -lt 0 ] && rpad=0
  printf '%*s%s%s%s%*s\n' "$lpad" '' "$AK_C_BOLD$c" "$title" "$AK_C_RESET" "$rpad" ''
  # subtitle (centred, dim)
  local slen2; slen2="$(ak_text_len "$sub")"
  lpad=$(((block_w - slen2) / 2)); [ "$lpad" -lt 0 ] && lpad=0
  rpad=$((block_w - lpad - slen2)); [ "$rpad" -lt 0 ] && rpad=0
  printf '%*s%s%s%s%*s\n' "$lpad" '' "$AK_C_DIM" "$sub" "$AK_C_RESET" "$rpad" ''
  # specs under the logo, aligned with its left edge
  local sw=$((block_w - base)); [ "$sw" -lt 10 ] && sw=10
  local sline trunc slen spad
  for sline in "${specs[@]}"; do
    trunc="$(ak_truncate "$sline" "$sw")"
    slen="$(ak_text_len "$trunc")"
    spad=$((block_w - base - slen)); [ "$spad" -lt 0 ] && spad=0
    printf '%*s%s%*s\n' "$base" '' "$(ak_spec_colored "$scheme" "$trunc")" "$spad" ''
  done
}

# Zip two pre-rendered blocks side by side (2-space gap)
ak_zip_blocks() {
  local left="$1" right="$2"
  local -a L=() R=()
  mapfile -t L <<< "$left"
  mapfile -t R <<< "$right"
  local rows=${#L[@]} i
  [ "${#R[@]}" -gt "$rows" ] && rows=${#R[@]}
  for ((i = 0; i < rows; i++)); do
    printf '%s  %s\n' "${L[$i]:-}" "${R[$i]:-}"
  done
}

ak_center_line() {
  local s="$1" cols len pad
  cols="$(ak_cols)"; len="$(ak_text_len "$s")"
  pad=$(((cols - len) / 2)); [ "$pad" -lt 0 ] && pad=0
  printf '%*s%s%s%s\n' "$pad" '' "$AK_C_DIM" "$s" "$AK_C_RESET"
}

# ── Dual-logo startup screen (responsive) ────────────────────
ak_logos_dual() {
  local cols; cols="$(ak_cols)"
  if [ "$cols" -ge 106 ]; then
    # Wide: full neofetch blocks side by side (logo + specs each)
    local bw=$(((cols - 4) / 2)) left right
    left="$(ak_logo_android_art | ak_fetch_block green "$((-bw))" "$(ak_termux_spec_lines)")"
    right="$(ak_logo_ubuntu_art | ak_fetch_block orange "$((-bw))" "$(ak_ubuntu_spec_lines 2>/dev/null || ak_ubuntu_spec_lines_compact)")"
    ak_zip_blocks "$left" "$right"
  elif [ "$cols" -ge 62 ]; then
    # Medium: compact logos side by side, specs under each logo
    local bw=$(((cols - 4) / 2)) left right
    left="$(ak_logo_android_art_small | ak_centered_logo_block green "TERMUX" "Android · Linux" "$(ak_termux_spec_lines_compact)" "$bw")"
    right="$(ak_logo_ubuntu_art_small | ak_centered_logo_block orange "UBUNTU" "Linux · proot-distro" "$(ak_ubuntu_spec_lines_compact)" "$bw")"
    ak_zip_blocks "$left" "$right"
  else
    # Narrow (phone portrait): stacked neofetch blocks, exactly like
    # the classic screenshots — logo left, specs right, per system.
    ak_logo_android_art_small | ak_fetch_block green 0 "$(ak_termux_spec_lines)"
    printf '\n'
    ak_logo_ubuntu_art_small | ak_fetch_block orange 0 "$(ak_ubuntu_spec_lines 2>/dev/null || ak_ubuntu_spec_lines_compact)"
  fi
}

# Full first screen: logos → date → (weather) → menu follows.
ak_startup_screen() {
  [ -t 1 ] && [ "${AK_CLEAR_SCREEN:-1}" = "1" ] && clear 2>/dev/null || true
  ak_logos_dual
  printf '\n'
  ak_center_line "$(ak_now 2>/dev/null) · $(date '+%A' 2>/dev/null)"
  if ak_is_yes "${AK_SHOW_WEATHER:-0}"; then
    printf '\n'; ak_step "$(ak_t 'Weather' 'هوای منطقه') · ${AK_WTTR_LOCATION}"
    ak_weather
  fi
  printf '\n'
}

# ── Per-environment splash screens (fetch + palette) ─────────
ak_splash_pause() {
  ak_is_yes "${AK_SPLASH_PAUSE:-0}" && ak_pause
  return 0
}

ak_show_termux_splash() {
  ak_is_yes "${AK_SHOW_SPLASH:-1}" || return 0
  printf '\n'
  ak_logo_android_art | ak_fetch_block green 0 "$(ak_termux_spec_lines)"
  printf '\n'; ak_color_palette; printf '\n'
  ak_splash_pause
}

ak_show_ubuntu_splash() {
  ak_is_yes "${AK_SHOW_SPLASH:-1}" || return 0
  printf '\n'
  ak_logo_ubuntu_art | ak_fetch_block orange 0 "$(ak_ubuntu_spec_lines 2>/dev/null || ak_ubuntu_spec_lines_compact)"
  printf '\n'; ak_color_palette; printf '\n'
  ak_splash_pause
}
