# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/shizuku.sh · Shizuku/rish bridge + GUI agent + automation
#
#  Shizuku lets an app run Android system commands (shell uid
#  2000) WITHOUT root. `rish` is its terminal client: a script
#  (`rish`) + dex files placed in $HOME, run as `rish -c CMD`.
#  Because Android cannot silently grant this, you enable it
#  ONCE (Shizuku app + wireless debugging / ADB), then this
#  bridge gives the agent real powers: screenshot, tap/swipe/
#  type, launch components, list packages — always through an
#  allowlist, always human-confirmed, always audit-logged.
# ─────────────────────────────────────────────────────────────

[ -n "${AK_SHIZUKU_LOADED:-}" ] && return 0 2>/dev/null || true
AK_SHIZUKU_LOADED=1

ak_rish_path() {
  if [ -n "${AK_RISH_PATH:-}" ] && [ -e "$AK_RISH_PATH" ]; then printf '%s' "$AK_RISH_PATH"; return 0; fi
  if ak_has rish; then command -v rish; return 0; fi
  local c
  for c in "$HOME/rish" "$AK_DIR/rish"; do
    if [ -f "$c" ]; then printf '%s' "$c"; return 0; fi
  done
  return 1
}

ak_shizuku_status() {
  printf '\n%s🛰️  Shizuku / rish bridge%s\n' "$AK_C_BOLD" "$AK_C_RESET"
  local r=""
  r="$(ak_rish_path 2>/dev/null)" || r=""
  if [ -n "$r" ]; then
    ak_system_line "rish" "$r ✓"
    local probe=""
    probe="$(ak_shizuku_exec "getprop ro.build.version.release" noconfirm 2>&1 | tail -n 1)"
    if [ -n "$probe" ]; then ak_system_line "Shizuku shell" "responding (Android $probe) ✓"
    else ak_system_line "Shizuku shell" "— rish found but Shizuku not replying (start Shizuku app)"; fi
  else
    ak_system_line "rish" "— not found. Run: kiya shizuku setup"
  fi
}

ak_shizuku_setup() {
  cat <<'EOF'

🛰️  Shizuku setup (one-time, ~5 minutes, no root needed)

  1. Install the Shizuku app (Play Store / GitHub: RikkaApps/Shizuku).
  2. Open Shizuku → "Start via wireless debugging" (Android 11+)
     or follow its ADB instructions from a computer once.
  3. Download rish from the Shizuku release (rish_shizuku.zip),
     unzip, and put the `rish` script + `rish_shizuku.dex` (etc.)
     into your Termux home:
        cp ~/rish* $HOME/            (inside Termux, wherever you unzipped)
        chmod +x $HOME/rish
  4. Grant permissions and register Termux once:
        $HOME/rish -c "pm grant com.termux android.permission.WRITE_EXTERNAL_STORAGE" 2>/dev/null || true
  5. Verify:  kiya shizuku status

  Afterwards the agent gains (allowlist only):
    screenshot · tap · swipe · type text · keyevent · launch app ·
    list packages · dumpsys battery · settings get
  Tip: set AK_RISH_PATH=$HOME/rish in ~/.termux-kiya/config
  if rish lives somewhere unusual.
EOF
}

# Allowlist check for a rish shell command string.
ak_shizuku_allowed() {
  local cmd="$1"
  case "$cmd" in
    *';'*|*'&'*|*'>'*|*'<'*) return 1 ;;
  esac
  case "$cmd" in
    *'|'*) return 1 ;;
  esac
  case "$cmd" in
    *'`'*|*'$('*|*$'\n'*) return 1 ;;
  esac
  case "$cmd" in
    *".."*|*INSTALL_PACKAGE*|*"action.DELETE"*|*ACTION_DELETE*) return 1 ;;
  esac
  case "$cmd" in
    "screencap "*|"screencap"|"input tap "*|"input swipe "*|"input text "*|\
    "input keyevent "*|"am start "*|"pm list packages"*|"pm path "*|\
    "uiautomator dump "*|"getprop "*|"dumpsys battery"|"settings get "*|\
    "rm /sdcard/Download/kiya-screen-"*|"settings put system screen_brightness "*|"cmd wifi status")
      return 0 ;;
    *) return 1 ;;
  esac
}

# ak_shizuku_exec CMD [confirm|noconfirm]
# Runs ONE allowlisted command through rish. Denials are audited.
ak_shizuku_exec() {
  local cmd="$1" mode="${2:-confirm}" r=""
  r="$(ak_rish_path 2>/dev/null)" || r=""
  if [ -z "$r" ]; then
    ak_err "rish not found — run: kiya shizuku setup"
    ak_audit_log "shizuku_exec" "denied-no-rish" "$cmd" 2>/dev/null || true
    return 1
  fi
  if ! ak_shizuku_allowed "$cmd"; then
    ak_err "Blocked by Shizuku allowlist: $cmd"
    ak_audit_log "shizuku_exec" "denied-allowlist" "$cmd" 2>/dev/null || true
    return 1
  fi
  if [ "${AK_PHONE_READONLY:-0}" = "1" ]; then
    ak_err "Readonly mode (AK_PHONE_READONLY=1) blocks: $cmd"
    ak_audit_log "shizuku_exec" "blocked-readonly" "$cmd" 2>/dev/null || true
    return 1
  fi
  if [ "$mode" != "noconfirm" ]; then
    ak_yes "Run via Shizuku: $cmd?" || { ak_info "Skipped."; ak_audit_log "shizuku_exec" "refused" "$cmd" 2>/dev/null || true; return 2; }
  fi
  local out; out="$("$r" -c "$cmd" 2>&1)" && {
    ak_audit_log "shizuku_exec" "ok" "$cmd" 2>/dev/null || true
    printf '%s' "$out"; return 0
  }
  ak_audit_log "shizuku_exec" "fail" "$cmd" 2>/dev/null || true
  printf '%s' "$out"
  return 1
}

# Screenshot through Shizuku → /sdcard/Download → local file.
# ak_phone_screenshot [OUTFILE]
# shellcheck disable=SC2120 # $1 is optional; bin/executor pass explicit paths
ak_phone_screenshot() {
  local out="${1:-$HOME/Pictures/kiya-agent/screen-$(ak_stamp).png}"
  mkdir -p "$(dirname "$out")"
  local remote
  remote="/sdcard/Download/kiya-screen-$(ak_stamp).png"
  ak_shizuku_exec "screencap -p $remote" noconfirm >/dev/null || {
    ak_err "Screenshot failed (Shizuku running? storage permission?)"; return 1; }
  if [ -f "$remote" ]; then
    cp "$remote" "$out" 2>/dev/null || true
  fi
  if [ -f "$out" ]; then
    ak_shizuku_exec "rm $remote" noconfirm >/dev/null 2>&1 || true
    ak_ok "Screenshot saved: $out"; ak_audit_log "screenshot" "ok" "$out" 2>/dev/null || true
  else ak_err "Screenshot taken but not readable at $remote (grant storage: termux-setup-storage)"; return 1; fi
}

# OCR a PNG with tesseract (host if present, else inside Ubuntu).
# ak_phone_ocr_text PNGFILE → text on stdout
ak_phone_ocr_text() {
  local img="$1"
  if ak_has tesseract; then tesseract "$img" stdout 2>/dev/null | head -n 60; return 0; fi
  ak_ubuntu_installed || return 1
  local r; r="$(ak_ubuntu_rootfs)"
  mkdir -p "$r/root/.kiya" || return 1
  cp "$img" "$r/root/.kiya/screen.png" || return 1
  ak_ubuntu_exec "command -v tesseract >/dev/null && tesseract /root/.kiya/screen.png stdout 2>/dev/null | head -n 60" 2>/dev/null
}

# ── GUI agent: screenshot → OCR → AI proposes tap/type → confirm → act ──
# ak_phone_gui_once TOOL
ak_phone_gui_once() {
  local tool="${1:-opencode}"
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed (GUI agent brain lives there)."; return 1; }
  ak_phone_screenshot >/dev/null || return 1
  local png=""; png="$(ls -t "$HOME/Pictures/kiya-agent"/screen-*.png 2>/dev/null | head -n 1)"
  [ -n "$png" ] && [ -f "$png" ] || { ak_err "No screenshot file found."; return 1; }
  printf '%s🖥️  Screen captured: %s%s\n' "$AK_C_DIM" "$png" "$AK_C_RESET"
  local ocr; ocr="$(ak_phone_ocr_text "$png" 2>/dev/null)"
  printf '%sOCR text:\n%s%s\n' "$AK_C_DIM" "${ocr:- (install tesseract for OCR: kiya cyber ocr / apt) }" "$AK_C_RESET"

  local r; r="$(ak_ubuntu_rootfs)"
  mkdir -p "$r/root/.kiya" || return 1
  cat > "$r/root/.kiya/gui-prompt.txt" <<EOF
You control this phone screen via Shizuku. Below is OCR text currently visible.
Reply with ONLY one single-line JSON object, no other text.
Allowed: {"action":"tap","value":"X Y"}  (screen coords in pixels)
         {"action":"swipe","value":"X1 Y1 X2 Y2 300"}
         {"action":"type_text","value":"text without quotes"}
         {"action":"keyevent","value":"66"}   (66=enter, 4=back, 3=home)
         {"action":"say","message":"what you see / done"}
Pick coordinates near the visible text you target. If unsure, use "say".

OCR:
$ocr
EOF
  local cmd; cmd="$(ak_ai_headless_command "$tool" chat /root/.kiya/gui-prompt.txt)" || return 1
  local resp; resp="$(ak_ubuntu_exec "$cmd" 2>/dev/null)"
  local json_line; json_line="$(printf '%s\n' "$resp" | grep '"action"' | head -n 1 || true)"
  [ -n "$json_line" ] || { ak_warn "GUI agent returned no JSON. Raw: $resp"; return 1; }
  printf '\n%sProposed GUI action:%s %s\n' "$AK_C_BOLD" "$AK_C_RESET" "$json_line"
  ak_phone_execute_json "$json_line"
}

# ── Automation: Termux:Boot + Termux:Widget hooks ─────────────
ak_automation_install() {
  local boot="$HOME/.termux/boot" shortcuts="$HOME/.shortcuts"
  mkdir -p "$boot" "$shortcuts" || { ak_err "Cannot create $boot / $shortcuts"; return 1; }
  cat > "$boot/kiya-boot" <<'EOF'
#!/data/data/com.termux/files/usr/bin/sh
# Kiya Pro — runs at boot (requires the Termux:Boot app)
termux-wake-lock 2>/dev/null
exec >>"$HOME/.termux-kiya/logs/boot.log" 2>&1
echo "[boot] kiya launcher started $(date 2>/dev/null)"
EOF
  cat > "$shortcuts/KiyaVoiceAgent" <<'EOF'
#!/data/data/com.termux/files/usr/bin/sh
exec kiya voice agent
EOF
  cat > "$shortcuts/KiyaPhoneStatus" <<'EOF'
#!/data/data/com.termux/files/usr/bin/sh
exec kiya phone status
EOF
  chmod +x "$boot/kiya-boot" "$shortcuts/KiyaVoiceAgent" "$shortcuts/KiyaPhoneStatus" 2>/dev/null || true
  rm -f "$boot/avid-boot" "$shortcuts/AvidVoiceAgent" "$shortcuts/AvidPhoneStatus" 2>/dev/null || true # pre-rename hooks (v4.4.9)
  ak_ok "Automation installed:"
  ak_system_line "Boot hook" "$boot/kiya-boot (needs Termux:Boot app)"
  ak_system_line "Widgets" "$shortcuts/KiyaVoiceAgent, KiyaPhoneStatus (needs Termux:Widget app)"
  ak_audit_log "automation" "ok" "boot+widget hooks installed" 2>/dev/null || true
}

ak_automation_status() {
  printf '\n%s🤖 Automation%s\n' "$AK_C_BOLD" "$AK_C_RESET"
  [ -x "$HOME/.termux/boot/kiya-boot" ] && ak_system_line "Boot hook" "installed ✓" \
                                       || ak_system_line "Boot hook" "— run: kiya automation install"
  [ -x "$HOME/.shortcuts/KiyaVoiceAgent" ] && ak_system_line "Widget: voice agent" "installed ✓" \
                                           || ak_system_line "Widget: voice agent" "—"
}

# ── Remote access status (Tailscale) ──────────────────────────
ak_remote_status() {
  printf '\n%s🌐 Remote access%s\n' "$AK_C_BOLD" "$AK_C_RESET"
  if ak_has tailscale; then
    local ip; ip="$(tailscale ip -4 2>/dev/null | head -n 1)"
    ak_system_line "Tailscale" "${ip:+$ip ✓ (use it for kiya api/web from your PC)}"
    [ -n "$ip" ] || ak_system_line "Tailscale" "installed, not connected"
  else
    ak_system_line "Tailscale" "— install the Tailscale app (recommended private remote access)"
  fi
  ak_system_line "Web dashboard" "127.0.0.1:${AK_WEB_PORT:-8765} (local)"
  ak_system_line "AI API provider" "127.0.0.1:${AK_API_PORT:-8766} (local; set AK_API_HOST=0.0.0.0 + token AK_API_TOKEN to expose via Tailscale)"
}
