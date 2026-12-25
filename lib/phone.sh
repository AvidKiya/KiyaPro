# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/phone.sh · phone control via Termux:API + AI agent
#
#  Requires the Termux:API *app* (F-Droid/GitHub build) plus the
#  `termux-api` package — every function degrades gracefully
#  with a clear message when a command is missing.
#
#  AI agent safety model:
#    • The AI (inside Ubuntu) may only *propose* one allowlisted
#      action as a single-line JSON object.
#    • Termux shows the proposal and a human must confirm
#      before anything executes (sensitive actions confirm again).
#    • The AI never gets arbitrary shell access to the phone side.
# ─────────────────────────────────────────────────────────────

[ -n "${AK_PHONE_LOADED:-}" ] && return 0 2>/dev/null || true
AK_PHONE_LOADED=1

# Audit fallback when lib/audit.sh is not loaded (e.g. isolated tests)
if ! declare -F ak_audit_log >/dev/null 2>&1; then ak_audit_log() { :; }; fi

# Mutating (state-changing) actions — blocked when AK_PHONE_READONLY=1.
# Read/report actions return 1 here.
ak_phone_is_mutating() {
  case "$1" in
    say|battery|device|wifi|status|clipboard_get|contacts|location|sms_list|call_log|notification_list) return 1 ;;
    *) return 0 ;;
  esac
}

# Actions that must NEVER be approved by voice alone — always require
# typing (or PIN/fingerprint) even in hands-free voice mode.
ak_phone_is_never_voice() {
  case "$1" in
    sms_send|call_make|share) return 0 ;;
    *) return 1 ;;
  esac
}

# Unified confirmation for agent-proposed actions.
# ak_phone_confirm_action ACTION [confirm|noconfirm|voice]
#  - readonly mode blocks mutating actions altogether
#  - AK_CONFIRM_MODE=pin|fingerprint is enforced in every mode
#  - mode=voice asks by voice first (ak_voice_confirm_yesno), typed fallback
ak_phone_confirm_action() {
  local action="$1" mode="${2:-confirm}"
  if [ "${AK_PHONE_READONLY:-0}" = "1" ] && ak_phone_is_mutating "$action"; then
    ak_err "Readonly mode (AK_PHONE_READONLY=1) blocks agent action '$action'."
    ak_audit_log "phone_agent" "blocked-readonly" "$action"
    return 1
  fi
  if [ "${AK_CONFIRM_MODE:-ask}" = "fingerprint" ] && ak_has termux-fingerprint; then
    if timeout 30 termux-fingerprint >/dev/null 2>&1; then
      ak_audit_log "phone_agent" "ok-fingerprint" "$action"; return 0
    fi
    ak_warn "Fingerprint failed — falling back to asking."
  fi
  if [ "${AK_CONFIRM_MODE:-ask}" = "pin" ] && [ -n "${AK_AGENT_PIN_SHA256:-}" ]; then
    local pin="" h=""
    printf 'Enter agent PIN: '
    read -rs pin || pin=""
    printf '\n'
    h="$(printf '%s' "$pin" | sha256sum 2>/dev/null | cut -d' ' -f1)"
    if [ -n "$h" ] && [ "$h" = "$AK_AGENT_PIN_SHA256" ]; then
      ak_audit_log "phone_agent" "ok-pin" "$action"; return 0
    fi
    ak_err "Wrong PIN — action refused."
    ak_audit_log "phone_agent" "denied-pin" "$action"
    return 1
  fi
  [ "$mode" = "noconfirm" ] && return 0
  if [ "$mode" = "voice" ] && declare -F ak_voice_confirm_yesno >/dev/null 2>&1; then
    ak_voice_confirm_yesno "$action"
    local rc=$?
    if [ "$rc" = "0" ]; then ak_audit_log "phone_agent" "ok-voice" "$action"; return 0; fi
    if [ "$rc" = "1" ]; then ak_warn "Voice answer: no — action refused."; ak_audit_log "phone_agent" "refused-voice" "$action"; return 1; fi
    ak_info "Voice confirmation unavailable — please confirm by typing."
  fi
  if [ -t 0 ]; then
    ak_yes "Execute '$action' on your phone?" && return 0
    ak_warn "Refused by user."
    ak_audit_log "phone_agent" "refused" "$action"
    return 1
  fi
  if [ "${AK_PHONE_CONFIRM:-0}" = "1" ]; then return 0; fi
  ak_err "Refusing '$action' in non-interactive mode (set AK_PHONE_CONFIRM=1 to allow)."
  ak_audit_log "phone_agent" "denied-noninteractive" "$action"
  return 1
}

ak_phone_missing() { # CMD — prints guidance, returns 1
  ak_warn "$1 not found — install the Termux:API app (F-Droid/GitHub) + pkg install termux-api"
  return 1
}

ak_phone_confirm_sensitive() { # LABEL
  local label="$1"
  if [ -t 0 ]; then
    ak_yes "Allow phone agent to $label?" && return 0
    ak_warn "Refused by user."; return 1
  fi
  if [ "${AK_PHONE_CONFIRM:-0}" = "1" ]; then return 0; fi
  ak_err "Refusing $label in non-interactive mode (set AK_PHONE_CONFIRM=1 to allow)."
  return 1
}

# ── Status ───────────────────────────────────────────────────
ak_phone_status() {
  # Battery
  if ak_has termux-battery-status; then
    local pct st
    pct="$(termux-battery-status 2>/dev/null | sed -n 's/.*"percentage"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' | head -n1)"
    st="$(termux-battery-status 2>/dev/null | sed -n 's/.*"status"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)"
    ak_system_line "Battery" "${pct:-?}% ${st:+· $st}"
  else ak_system_line "Battery" "— (Termux:API missing)"; fi

  ak_system_line "Device" "$(ak_device_model 2>/dev/null) · $(ak_android_release 2>/dev/null)"

  if ak_has termux-wifi-connectioninfo; then
    local ssid sig
    ssid="$(termux-wifi-connectioninfo 2>/dev/null | sed -n 's/.*"ssid"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)"
    sig="$(termux-wifi-connectioninfo 2>/dev/null | sed -n 's/.*"signal_strength"[[:space:]]*:[[:space:]]*\([0-9-]*\).*/\1/p' | head -n1)"
    ak_system_line "WiFi" "${ssid:-not connected}${sig:+ · ${sig}%}"
  else ak_system_line "WiFi" "—"; fi

  if ak_has termux-brightness; then
    ak_system_line "Brightness" "$(termux-brightness 2>/dev/null | head -n1)"
  else ak_system_line "Brightness" "—"; fi

  if ak_has termux-volume; then
    local vol
    vol="$(termux-volume media 2>/dev/null | head -n1)"
    ak_system_line "Media vol" "${vol:-?}"
  else ak_system_line "Media vol" "—"; fi

  ak_system_line "Storage" "$(ak_storage 2>/dev/null)"
  ak_has termux-clipboard-get && ak_system_line "Clipboard" "available" \
                               || ak_system_line "Clipboard" "—"
}

# ── Individual actions ───────────────────────────────────────
ak_phone_toast() {
  local msg="${1:-Avid agent}"
  if ak_has termux-toast; then termux-toast "$msg" 2>/dev/null || true
  else printf '🤖 %s\n' "$msg"; fi
}

ak_phone_notify() { # TITLE TEXT
  local title="${1:-Avid Agent}" text="${2:-}"
  ak_has termux-notification || { ak_phone_missing termux-notification; return 1; }
  termux-notification -t "$title" -c "$text" -i avid-agent --priority high 2>/dev/null || \
    termux-notification -t "$title" -c "$text" -i avid-agent 2>/dev/null || true
  printf 'Notification sent: %s\n' "$title"
}

ak_phone_open_url() { # URL
  local url="$1"
  case "$url" in http://*|https://*) : ;; *) ak_err "Only http(s) URLs are allowed: $url"; return 1 ;; esac
  if ak_has termux-open-url; then termux-open-url "$url"
  elif ak_has am; then am start -a android.intent.action.VIEW -d "$url" >/dev/null 2>&1
  else ak_phone_missing termux-open-url; return 1; fi
}

ak_phone_open_app() { # PACKAGE
  local pkg="$1"
  case "$pkg" in
    ''|*[!A-Za-z0-9_.]*) ak_err "Invalid package name: $pkg"; return 1 ;;
  esac
  ak_has am || { ak_phone_missing am; return 1; }
  am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER \
    -p "$pkg" >/dev/null 2>&1 || {
      ak_warn "Could not launch $pkg (not installed?)"; return 1; }
}

ak_phone_share() { # TEXT
  local text="$1"
  ak_has termux-share || { ak_phone_missing termux-share; return 1; }
  printf '%s' "$text" | termux-share -a send -t text/plain >/dev/null 2>&1 || true
}

ak_phone_clipboard_set() { # TEXT
  ak_has termux-clipboard-set || { ak_phone_missing termux-clipboard-set; return 1; }
  printf '%s' "${1:-}" | termux-clipboard-set >/dev/null 2>&1 || true
}

ak_phone_clipboard_get() {
  ak_phone_confirm_sensitive "read the clipboard" || return 1
  ak_has termux-clipboard-get || { ak_phone_missing termux-clipboard-get; return 1; }
  termux-clipboard-get 2>/dev/null
}

ak_phone_wakelock() { # on|off
  case "$1" in
    on)  ak_has termux-wake-lock && termux-wake-lock ;;
    off) ak_has termux-wake-unlock && termux-wake-unlock ;;
    *) ak_err "Usage: wakelock on|off"; return 1 ;;
  esac
}

ak_phone_volume() { # up|down|0-15
  ak_has termux-volume || { ak_phone_missing termux-volume; return 1; }
  termux-volume media "$1" >/dev/null 2>&1 || termux-volume media up >/dev/null 2>&1 || true
}

ak_phone_brightness() { # 0-255
  ak_has termux-brightness || { ak_phone_missing termux-brightness; return 1; }
  case "$1" in ''|*[!0-9]*) ak_err "Brightness must be 0-255"; return 1 ;; esac
  termux-brightness "$1" >/dev/null 2>&1 || true
}

ak_phone_vibrate() { # milliseconds
  local ms="${1:-500}"
  case "$ms" in ''|*[!0-9]*) ms=500 ;; esac
  ak_has termux-vibrate && termux-vibrate -d "$ms" >/dev/null 2>&1 || true
}

ak_phone_contacts() {
  ak_phone_confirm_sensitive "list contacts" || return 1
  ak_has termux-contact-list || { ak_phone_missing termux-contact-list; return 1; }
  termux-contact-list 2>/dev/null
}

ak_phone_camera() { # back|front
  local facing="${1:-back}" dir file
  ak_phone_confirm_sensitive "take a photo" || return 1
  ak_has termux-camera-photo || { ak_phone_missing termux-camera-photo; return 1; }
  dir="$HOME/Pictures/avid-agent"; mkdir -p "$dir"
  file="$dir/photo-$(ak_stamp).jpg"
  if [ "$facing" = "front" ]; then
    termux-camera-photo -f "$file" 2>/dev/null || true
  else
    termux-camera-photo "$file" 2>/dev/null || true
  fi
  if [ -f "$file" ]; then ak_ok "Photo saved: $file"; else ak_err "Camera capture failed (permission?)"; return 1; fi
}

ak_phone_location() { # gps|network
  local provider="${1:-gps}"
  ak_phone_confirm_sensitive "access device location" || return 1
  ak_has termux-location || { ak_phone_missing termux-location; return 1; }
  case "$provider" in gps|network|passive) : ;; *) provider=gps ;; esac
  termux-location -p "$provider" 2>/dev/null
}


# ── Extended actions (v4 complete matrix) ────────────────────
ak_phone_torch() { # on|off
  ak_has termux-torch || { ak_phone_missing termux-torch; return 1; }
  case "$1" in
    on)  termux-torch on  >/dev/null 2>&1 || true ;;
    off) termux-torch off >/dev/null 2>&1 || true ;;
    *) ak_err "Usage: torch on|off"; return 1 ;;
  esac
}

ak_phone_sms_list() { # [count]
  ak_phone_confirm_sensitive "list recent SMS" || return 1
  ak_has termux-sms-list || { ak_phone_missing termux-sms-list; return 1; }
  local n="${1:-5}"; case "$n" in ''|*[!0-9]*) n=5 ;; esac
  termux-sms-list -l "$n" 2>/dev/null
}

ak_phone_sms_send() { # NUMBER MESSAGE (never-voice sensitive)
  local num="$1" msg="$2" re='^[+0-9][0-9]*$'
  ak_phone_confirm_sensitive "send an SMS" || return 1
  [ -n "$num" ] && [[ $num =~ $re ]] || { ak_err "Invalid phone number: $num"; return 1; }
  ak_has termux-sms-send || { ak_phone_missing termux-sms-send; return 1; }
  termux-sms-send -n "$num" "$msg" >/dev/null 2>&1 && ak_ok "SMS sent to $num" || { ak_err "SMS send failed"; return 1; }
}

ak_phone_call_make() { # NUMBER (never-voice sensitive; opens dialer)
  local num="$1" re='^[+0-9][0-9]*$'
  ak_phone_confirm_sensitive "place a phone call" || return 1
  [ -n "$num" ] && [[ $num =~ $re ]] || { ak_err "Invalid phone number: $num"; return 1; }
  ak_has am || { ak_phone_missing am; return 1; }
  am start -a android.intent.action.DIAL -d "tel:$num" >/dev/null 2>&1 && ak_ok "Dialer opened for $num" || { ak_err "Could not open dialer"; return 1; }
}

ak_phone_call_log() { # [count]
  ak_phone_confirm_sensitive "read the call log" || return 1
  ak_has termux-call-log || { ak_phone_missing termux-call-log; return 1; }
  local n="${1:-5}"; case "$n" in ''|*[!0-9]*) n=5 ;; esac
  termux-call-log -l "$n" 2>/dev/null
}

ak_phone_notification_list() {
  ak_has termux-notification-list || { ak_phone_missing termux-notification-list; return 1; }
  termux-notification-list 2>/dev/null
}

ak_phone_wallpaper() { # IMAGEFILE
  local f="$1"
  [ -f "$f" ] || { ak_err "Wallpaper file not found: $f"; return 1; }
  ak_has termux-wallpaper || { ak_phone_missing termux-wallpaper; return 1; }
  termux-wallpaper -f "$f" >/dev/null 2>&1 && ak_ok "Wallpaper set from $f" || { ak_err "Wallpaper failed"; return 1; }
}

# ── JSON action parsing/execution (agent output) ─────────────
ak_phone_json_field() { # JSON_LINE KEY -> value (simple, no escaped quotes in values)
  printf '%s' "$1" | sed -n "s/.*\"$2\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\\1/p" | head -n 1
}

# ak_phone_execute ACTION TITLE TEXT MESSAGE URL VALUE PACKAGE
ak_phone_execute() {
  local action="$1" title="$2" text="$3" message="$4" url="$5" value="$6" pkg="$7" to="${8:-}"
  [ -n "$message" ] || message="$text"
  if [ "${AK_PHONE_READONLY:-0}" = "1" ] && ak_phone_is_mutating "$action"; then
    ak_err "Readonly mode (AK_PHONE_READONLY=1) blocks '$action'."
    ak_audit_log "phone_exec" "blocked-readonly" "$action"
    return 1
  fi
  case "$action" in
    say)           printf '🤖 %s\n' "$message" ;;
    toast)         ak_phone_toast "$message" ;;
    notify)        ak_phone_notify "$title" "${text:-$message}" ;;
    open_url)      ak_phone_open_url "$url" ;;
    open_app)      ak_phone_open_app "$pkg" ;;
    share)         ak_phone_share "$message" ;;
    clipboard_set) ak_phone_clipboard_set "$message" ;;
    clipboard_get) ak_phone_clipboard_get ;;
    wakelock_on)   ak_phone_wakelock on ;;
    wakelock_off)  ak_phone_wakelock off ;;
    volume_up)     ak_phone_volume up ;;
    volume_down)   ak_phone_volume down ;;
    volume_set)    ak_phone_volume "$value" ;;
    brightness)    ak_phone_brightness "$value" ;;
    camera)        ak_phone_camera "${value:-back}" ;;
    location)      ak_phone_location "${value:-gps}" ;;
    vibrate)         ak_phone_vibrate "${value:-500}" ;;
    contacts)        ak_phone_contacts ;;
    torch)           ak_phone_torch "$value" ;;
    sms_list)        ak_phone_sms_list "$value" ;;
    sms_send)        ak_phone_sms_send "$to" "$message" ;;
    call_make)       ak_phone_call_make "$to" ;;
    call_log)        ak_phone_call_log "$value" ;;
    notification_list) ak_phone_notification_list ;;
    wallpaper)       ak_phone_wallpaper "$value" ;;
    screenshot)
      if declare -F ak_phone_screenshot >/dev/null 2>&1; then ak_phone_screenshot "$value"
      else ak_err "Screenshot needs the Shizuku bridge (avid shizuku setup)"; return 1; fi ;;
    ubuntu_task)
      if declare -F ak_ubuntu_workspace_task >/dev/null 2>&1; then ak_ubuntu_workspace_task "${AK_AGENT_TOOL:-opencode}" "${message:-$text}"
      else ak_err "Ubuntu task runner unavailable (lib/capabilities.sh missing)"; return 1; fi ;;
    tap|swipe|type_text|keyevent)
      declare -F ak_shizuku_exec >/dev/null 2>&1 || { ak_err "GUI actions need the Shizuku bridge (avid shizuku setup)"; return 1; }
      case "$action" in
        tap)       ak_shizuku_exec "input tap $value" ;;
        swipe)     ak_shizuku_exec "input swipe $value" ;;
        type_text) tval="$(printf '%s' "$value" | sed 's/ /%s/g')"; ak_shizuku_exec "input text $tval" ;;
        keyevent)  ak_shizuku_exec "input keyevent $value" ;;
      esac ;;
    battery|device|wifi|status) ak_phone_status ;;
    *) ak_err "Unknown phone action: $action"; return 1 ;;
  esac
}

# Execute one JSON line (used by the agent loop + tests)
ak_phone_execute_json() {
  local json="$1"
  local action title text message url value pkg to
  action="$(ak_phone_json_field "$json" action)"
  title="$(ak_phone_json_field "$json" title)"
  text="$(ak_phone_json_field "$json" text)"
  message="$(ak_phone_json_field "$json" message)"
  url="$(ak_phone_json_field "$json" url)"
  value="$(ak_phone_json_field "$json" value)"
  pkg="$(ak_phone_json_field "$json" package)"
  to="$(ak_phone_json_field "$json" to)"
  [ -n "$action" ] || { ak_err "No action found in: $json"; return 1; }
  if ak_phone_execute "$action" "$title" "$text" "$message" "$url" "$value" "$pkg" "$to"; then
    ak_audit_log "phone_exec" "ok" "$action"
    return 0
  fi
  ak_audit_log "phone_exec" "fail" "$action"
  return 1
}

# ── AI phone agent (single task + interactive loop) ──────────
ak_phone_agent_once() { # TOOL TASK [confirm|noconfirm]
  local tool="${1:-opencode}" task="${2:-}" confirm_mode="${3:-confirm}"
  case "$tool" in
    mimo|opencode|claude|codex|gemini|aider|qwen|copilot) : ;;
    *) ak_err "Unknown AI tool: $tool"; return 2 ;;
  esac
  [ -n "$task" ] || return 1
  local have_ai=0
  AK_PHONE_LAST_NOACTION=0; export AK_PHONE_LAST_NOACTION
  if ak_ubuntu_installed && ak_ai_present_in_ubuntu "$tool" 2>/dev/null; then have_ai=1; fi

  local resp="" json_line=""
  if [ "$have_ai" = "1" ]; then
    local r; r="$(ak_ubuntu_rootfs)"
    mkdir -p "$r/root/.avid-launcher" || return 1
    local mem_ctx=""
    if declare -F ak_memory_context >/dev/null 2>&1; then mem_ctx="$(ak_memory_context)"; fi
    cat > "$r/root/.avid-launcher/phone-prompt.txt" <<EOF
You are a phone-control planner on the user's own phone. The user asks for an action.
Reply with ONLY one single-line JSON object, no other text, no markdown.
Allowed actions (field "action"):
 say, toast, notify, open_url, open_app, share, clipboard_set, clipboard_get,
 wakelock_on, wakelock_off, volume_up, volume_down, volume_set, brightness,
 camera, location, vibrate, contacts, battery, device, wifi, status,
 torch, sms_list, sms_send, call_make, call_log, notification_list,
 screenshot, wallpaper, tap, swipe, type_text, keyevent, ubuntu_task
Optional string fields: "title", "text", "message", "url", "value", "package", "to".
Use "to" for the phone number in sms_send/call_make. Values must not contain double quotes.
For info questions use battery/device/wifi/status.
For camera set "value" to "back" or "front". For location "value" is "gps" or "network".
For tap "value" is "X Y" pixel coordinates; swipe "X1 Y1 X2 Y2 MS"; type_text "value" is the text.
For open_app use the Android package name in "package".
Only use an action that truly exists above. Never ask for shell commands.
For anything that is NOT a phone action (download, convert, research, coding, files, web pages, installing tools), reply {"action":"ubuntu_task","message":"<the full user task>"} - it runs in Ubuntu and may install whatever tools it needs.
Recent user context (may be empty):
$mem_ctx

User task: $task
EOF
    local cmd; cmd="$(ak_ai_headless_command "$tool" chat /root/.avid-launcher/phone-prompt.txt)" || return 1
    resp="$(ak_ubuntu_exec "$cmd" 2>/dev/null)"
    json_line="$(printf '%s\n' "$resp" | grep '"action"' | head -n 1 || true)"
  fi
  if [ -z "$json_line" ]; then
    # Offline local intent engine (Persian/English rules) — works with no AI at all.
    if ak_has python3 && [ -f "$AK_DIR/scripts/intent_local.py" ]; then
      json_line="$(python3 "$AK_DIR/scripts/intent_local.py" "$task" 2>/dev/null | head -n 1)"
      [ -n "$json_line" ] && ak_info "Local intent matched (no AI needed): $json_line"
    fi
  fi
  if [ -z "$json_line" ]; then
    ak_warn "No action found (the AI gave no JSON and no local rule matched). Raw AI reply:"
    printf '%s\n' "$resp" | tail -n 5
    ak_warn "Install a brain (avid ai mimo) or try a phrasing like: toast hello / باتری"
    AK_PHONE_LAST_NOACTION=1
    return 1
  fi
  printf '\n%sProposed action:%s %s\n' "$AK_C_BOLD" "$AK_C_RESET" "$json_line"
  local act; act="$(ak_phone_json_field "$json_line" action)"
  if declare -F ak_memory_add >/dev/null 2>&1; then ak_memory_add "task=$task action=$act"; fi
  case "$confirm_mode" in
    voice)
      if ak_phone_is_never_voice "$act"; then
        ak_warn "'$act' is on the never-voice list — voice approval is not enough, confirming by typing."
        ak_phone_confirm_action "$act" confirm || { ak_info "Skipped."; return 2; }
      else
        ak_phone_confirm_action "$act" voice || { ak_info "Skipped."; return 2; }
      fi ;;
    noconfirm)
      if [ "${AK_CONFIRM_MODE:-ask}" = "pin" ] || [ "${AK_CONFIRM_MODE:-ask}" = "fingerprint" ]; then
        ak_phone_confirm_action "$act" noconfirm || { ak_info "Skipped."; return 2; }
      fi ;;
    *) ak_phone_confirm_action "$act" confirm || { ak_info "Skipped."; return 2; } ;;
  esac
  if [ "$act" = "ubuntu_task" ]; then
    local utask; utask="$(ak_phone_json_field "$json_line" message)"
    [ -n "$utask" ] || utask="$task"
    if declare -F ak_ubuntu_workspace_task >/dev/null 2>&1; then
      ak_ubuntu_workspace_task "$tool" "$utask"
      return $?
    fi
    ak_err "Ubuntu task runner unavailable (lib/capabilities.sh missing - re-run install.sh)."
    return 1
  fi
  ak_phone_execute_json "$json_line"
}

# Interactive loop: ak_phone_agent [TOOL]
ak_phone_agent() {
  local tool="${1:-opencode}"
  case "$tool" in
    mimo|opencode|claude|codex|gemini|aider|qwen|copilot) : ;;
    *) ak_err "Unknown AI tool: $tool"; return 2 ;;
  esac
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed yet (phone agent brain lives in Ubuntu)."; return 1; }
  ak_ai_present_in_ubuntu "$tool" 2>/dev/null || {
    ak_err "$tool is not installed in Ubuntu yet — run: avid ai $tool"; return 1; }

  ak_banner "PHONE AGENT" "Brain: $tool · hands: Termux:API · you approve every action"
  printf 'Examples: "battery and wifi status", "toast well done",\n'
  printf '"notify me: backup finished", "open youtube" (package), "photo with front camera"\n\n'

  local task=""
  while true; do
    printf '%s📱 Phone task (q to quit): %s' "$AK_C_CYAN" "$AK_C_RESET"
    read -r task || break
    case "$task" in
      q|Q|quit|exit) break ;;
      '') continue ;;
    esac
    ak_phone_agent_once "$tool" "$task" || true
    printf '\n'
  done
}
