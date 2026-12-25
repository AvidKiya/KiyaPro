# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/voice.sh · talk to the phone agent (STT → agent → TTS)
#
#  Pipeline:
#    🎙️ record (Termux:API mic / sox)
#      → transcribe (Android speech recognizer if present, else
#        offline Vosk/Whisper inside Ubuntu — Persian models)
#      → phone agent proposes ONE allowlisted action (lib/phone.sh)
#      → you confirm (Enter key, or hands-free auto-confirm)
#      → execute + speak the result back (Termux:API TTS)
#
#  Everything degrades gracefully: no mic command → type instead;
#  no STT engine → clear install hint; no TTS → print only.
# ─────────────────────────────────────────────────────────────

[ -n "${AK_VOICE_LOADED:-}" ] && return 0 2>/dev/null || true
AK_VOICE_LOADED=1

ak_voice_dir() {
  local d="$AK_DIR/voice"
  mkdir -p "$d" 2>/dev/null || true
  printf '%s' "$d"
}

ak_voice_status() {
  printf '\n%s🎙️ Voice status%s\n' "$AK_C_BOLD" "$AK_C_RESET"
  if ak_has termux-microphone-record; then
    ak_system_line "Mic record" "termux-microphone-record ✓"
  elif ak_has rec; then
    ak_system_line "Mic record" "sox rec ✓"
  else
    ak_system_line "Mic record" "— install Termux:API app (or pkg install sox)"
  fi
  if ak_has termux-speech-to-text; then
    ak_system_line "Android STT" "termux-speech-to-text ✓"
  elif ak_has termux-speech-recognize; then
    ak_system_line "Android STT" "termux-speech-recognize ✓"
  else
    ak_system_line "Android STT" "— (offline engine below is used)"
  fi
  local r; r="$(ak_ubuntu_rootfs 2>/dev/null)"
  if [ -n "$r" ] && [ -d "$r/opt/voice-venv" ]; then
    ak_system_line "Offline STT" "Vosk venv ✓ ($( { [ -d "$r/root/.kiya/vosk-model-fa" ] || [ -d "$r/root/.avid-launcher/vosk-model-fa" ]; } && echo 'fa ✓' || echo 'no fa model') · $( { [ -d "$r/root/.kiya/vosk-model-en-us" ] || [ -d "$r/root/.avid-launcher/vosk-model-en-us" ]; } && echo 'en ✓' || echo 'no en model'))"
  elif [ -n "$r" ] && { [ -d "$r/root/.kiya/vosk-model-fa" ] || [ -d "$r/root/.avid-launcher/vosk-model-fa" ]; }; then
    ak_system_line "Offline STT" "model present (venv missing?)"
  else
    ak_system_line "Offline STT" "— run: kiya voice install"
  fi
  if ak_has termux-tts-speak; then
    ak_system_line "TTS speak" "termux-tts-speak ✓"
  else
    ak_system_line "TTS speak" "— (install Termux:API app; agent replies are printed)"
  fi
  ak_system_line "Language" "${AK_VOICE_LANG:-fa} (TTS: ${AK_VOICE_TTS_LANG:-fa-IR})"
  ak_system_line "Record secs" "${AK_VOICE_SECONDS:-6}"
  ak_system_line "Hands-free confirm" "$( [ "${AK_VOICE_HANDSFREE:-1}" = "1" ] && echo on || echo off ) (بله/yes)"
  ak_system_line "Wake word" "${AK_VOICE_WAKEWORD:-kiya}"
  ak_system_line "Confirm mode" "${AK_CONFIRM_MODE:-ask} · readonly: ${AK_PHONE_READONLY:-0}"
}

# ── Recording ────────────────────────────────────────────────
# ak_voice_record SECONDS OUTFILE
ak_voice_record() {
  local secs="${1:-${AK_VOICE_SECONDS:-6}}" out="$2"
  mkdir -p "$(dirname "$out")"
  if ak_has termux-microphone-record; then
    # Termux:API recorder: -l seconds limit, -f output file
    if timeout 30 termux-microphone-record -l "$secs" -f "$out" >/dev/null 2>&1 && [ -s "$out" ]; then
      return 0
    fi
    ak_warn "termux-microphone-record failed (mic permission?)."
    return 1
  fi
  if ak_has rec; then
    if timeout $((secs + 10)) rec -q -c 1 -r 16000 -b 16 "$out" >/dev/null 2>&1 && [ -s "$out" ]; then
      return 0
    fi
    ak_warn "sox rec failed (no audio device in this environment?)."
    return 1
  fi
  ak_err "No microphone recorder available. Install the Termux:API app (preferred) or: pkg install sox"
  return 1
}

# Ask Android's own speech recognizer (when the command exists).
# Prints transcript on stdout; returns 1 when unavailable/empty.
ak_voice_android_recognize() {
  local cmd=""
  if ak_has termux-speech-to-text; then cmd=termux-speech-to-text
  elif ak_has termux-speech-recognize; then cmd=termux-speech-recognize
  else return 1; fi
  local out
  out="$(timeout 20 "$cmd" 2>/dev/null | head -n 5)" || return 1
  out="$(ak_trim "$out")"
  [ -n "$out" ] || return 1
  printf '%s' "$out"
}

# Transcribe an audio file with the offline engine inside Ubuntu.
# ak_voice_transcribe_file AUDIOFILE [lang]
ak_voice_transcribe_file() {
  local audio="$1" lang="${2:-${AK_VOICE_LANG:-fa}}"
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed (offline STT lives there)."; return 1; }
  local r dst inside
  r="$(ak_ubuntu_rootfs)"
  mkdir -p "$r/root/.kiya" || return 1
  dst="$r/root/.kiya/voice-input$(printf '%s' "$audio" | sed -n 's/\(.*\)\.\([A-Za-z0-9]*\)$/.\2/p')"
  [ "$dst" != "$r/root/.kiya/voice-input" ] || dst="$r/root/.kiya/voice-input.wav"
  cp "$audio" "$dst" || { ak_err "Cannot copy audio into Ubuntu rootfs."; return 1; }
  inside="/root/.kiya/$(basename "$dst")"
  case "$lang" in fa|en|auto) : ;; *) lang=auto ;; esac
  local cmd="if [ -x /opt/voice-venv/bin/python ]; then exec /opt/voice-venv/bin/python /root/.kiya/stt_transcribe.py '$inside' '$lang'; else exec python3 /root/.kiya/stt_transcribe.py '$inside' '$lang'; fi"
  local out; out="$(ak_ubuntu_exec "$cmd" 2>/dev/null)"
  rm -f "$dst" 2>/dev/null || true
  printf '%s' "$out"
}

# Full listen pipeline: Android recognizer first (if present),
# otherwise record + offline transcribe. Prints transcript only.
ak_voice_listen() {
  local lang="${1:-${AK_VOICE_LANG:-fa}}" secs="${2:-${AK_VOICE_SECONDS:-6}}"
  local txt=""
  if [ "${3:-}" != "offline" ]; then
    txt="$(ak_voice_android_recognize)" && { printf '%s' "$txt"; return 0; }
  fi
  local f; f="$(ak_voice_dir)/last-recording.wav"
  printf '%s🎙️ Listening (%ss)…%s\n' "$AK_C_CYAN" "$secs" "$AK_C_RESET" >&2
  ak_voice_record "$secs" "$f" >&2 || return 1
  txt="$(ak_voice_transcribe_file "$f" "$lang")"
  rm -f "$f" 2>/dev/null || true
  txt="$(ak_trim "$txt")"
  [ -n "$txt" ] || { ak_err "Could not understand audio (empty transcript). Install the voice pack: kiya voice install" >&2; return 1; }
  printf '%s' "$txt"
}

# ── Speaking (TTS) ───────────────────────────────────────────
ak_voice_speak() {
  local text="$1" lang=""
  [ -n "$text" ] || return 0
  printf '🤖 %s\n' "$(ak_fa_display "$text")"
  ak_has termux-tts-speak || return 0
  case "$text" in
    *[!-~]*) lang="${AK_VOICE_TTS_LANG:-fa-IR}" ;;   # non-ASCII → Persian default
    *) lang="en-US" ;;
  esac
  timeout 30 termux-tts-speak -l "$lang" "$text" >/dev/null 2>&1 || true
}


# Ask "shall I do <label>?" by voice. Returns 0=yes, 1=no, 2=unavailable.
ak_voice_confirm_yesno() { # LABEL
  local label="${1:-action}" txt="" low=""
  ak_voice_speak "می‌خواهم این کار را انجام دهم: $label. بله یا نه؟"
  txt="$(ak_voice_listen "${AK_VOICE_LANG:-fa}" 2>/dev/null)" || return 2
  [ -n "$txt" ] || return 2
  printf '🎙️ %s\n' "$(ak_fa_display "$txt")"
  low="$(printf '%s' "$txt" | tr '[:upper:]' '[:lower:]')"
  case "$low" in
    *yes*|*yeah*|*ok*|*confirm*|*go\ ahead*) return 0 ;;
    *no*|*cancel*|*stop*) return 1 ;;
  esac
  case "$txt" in
    *بله*|*آره*|*اره*|*حله*|*بزن*|*اجرا*|*تایید*|*تأیید*) return 0 ;;
    *لغو*|*نکن*|*متوقف*) return 1 ;;
    *نه*) return 1 ;;
  esac
  return 2
}

# Run one spoken/typed task through the agent with the right confirm mode.
# ak_voice_process_task TOOL TASK
ak_voice_process_task() {
  local tool="$1" task="$2" mode="confirm"
  [ "${AK_VOICE_HANDSFREE:-1}" = "1" ] && mode="voice"
  if declare -F ak_memory_add >/dev/null 2>&1; then ak_memory_add "voice-task=$task"; fi
  printf '\n%s🤖 Agent is planning…%s\n' "$AK_C_DIM" "$AK_C_RESET"
  AK_PHONE_LAST_NOACTION=0
  local rc=0
  ak_phone_agent_once "$tool" "$task" "$mode" || rc=$?
  if [ "$rc" = "0" ]; then
    ak_voice_speak "انجام شد"
    return 0
  fi
  if [ "$rc" != "2" ] && [ "${AK_PHONE_LAST_NOACTION:-0}" = "1" ]; then
    ak_info "این کار گوشی نبود — ایجنت اوبونتو انجامش می‌دهد…"
    if ak_ubuntu_workspace_task "$tool" "$task"; then
      ak_voice_speak "انجام شد"
      return 0
    fi
  fi
  ak_voice_speak "انجام نشد یا لغو شد"
  return 1
}

# Wake-word hands-free loop: say the wake word, then your task.
# Say خداحافظ / quit to stop. (ak_voice_wake_loop [TOOL])
ak_voice_wake_loop() {
  local tool="${1:-opencode}" wake="${AK_VOICE_WAKEWORD:-Kiya}"
  ak_banner "WAKE-WORD LOOP" "Say '$wake' then your task · خداحافظ = stop"
  local txt="" task="" low=""
  while true; do
    txt="$(ak_voice_listen "${AK_VOICE_LANG:-fa}" 2>/dev/null)" || txt=""
    [ -n "$txt" ] || continue
    printf '🎙️ %s\n' "$(ak_fa_display "$txt")"
    low="$(printf '%s' "$txt" | tr '[:upper:]' '[:lower:]')"
    case "$txt" in *خداحافظ*|*خروج*|*قطع*) break ;; esac
    case "$low" in *quit*|*exit*|*"stop listening"*) break ;; esac
    if task="$(ak_kiya_wake_extract "$txt")"; then
      task="$(ak_trim "$task")"
      if [ -z "$task" ]; then
        ak_voice_speak "بله، گوش می‌دهم"
        task="$(ak_voice_listen "${AK_VOICE_LANG:-fa}" 2>/dev/null)" || continue
        task="$(ak_trim "$task")"
      fi
      [ -n "$task" ] || continue
      printf '📝 %s\n' "$task"
      ak_voice_process_task "$tool" "$task" || true
    fi
  done
}


# Wake-word extraction for the Kiya assistant home + wake loop.
# ak_kiya_wake_extract TEXT -> prints remainder after the wake word; rc1 if absent.
ak_kiya_wake_extract() {
  local txt="$1" wake="${AK_VOICE_WAKEWORD:-Kiya}" low="" wlow="" pat=""
  low="$(printf '%s' "$txt" | tr '[:upper:]' '[:lower:]')"
  wlow="$(printf '%s' "$wake" | tr '[:upper:]' '[:lower:]')"
  case "$low" in
    *kiya*|*کیا*|*"$wlow"*) ;;
    *) return 1 ;;
  esac
  pat="kiya|کیا|$wake"
  printf '%s' "$txt" | sed -E "s/$pat//gi" | sed -E 's/^[[:space:]،:]+//; s/[[:space:]]+$//'
}

# Best hands-free scan path right now: offline (mic + Ubuntu STT) preferred
# over repeatedly popping the Android recognizer. Prints offline|android.
ak_kiya_scan_mode() {
  local r=""
  if { ak_has termux-microphone-record || ak_has rec; } && ak_ubuntu_installed; then
    r="$(ak_ubuntu_rootfs)"
    if [ -d "$r/opt/voice-venv" ] || [ -d "$r/root/.kiya/vosk-model-fa" ] || [ -d "$r/root/.kiya/vosk-model-en-us" ] || [ -d "$r/root/.avid-launcher/vosk-model-fa" ] || [ -d "$r/root/.avid-launcher/vosk-model-en-us" ]; then
      printf 'offline'; return 0
    fi
  fi
  ak_has termux-speech-to-text && { printf 'android'; return 0; }
  ak_has termux-speech-recognize && { printf 'android'; return 0; }
  return 1
}

ak_kiya_voice_available() {
  [ -n "$(ak_kiya_scan_mode 2>/dev/null)" ]
}

# Core Kiya router (no menu navigation): phone agent first, Ubuntu
# workspace agent as automatic fallback. Used by every Kiya surface.
ak_kiya_task_core() {
  local tool="${1:-opencode}" task="${2:-}" mode="${3:-confirm}" rc=0
  task="$(ak_trim "$task")"
  [ -n "$task" ] || return 0
  if declare -F ak_memory_add >/dev/null 2>&1; then ak_memory_add "kiya ($mode): $task"; fi
  AK_PHONE_LAST_NOACTION=0; export AK_PHONE_LAST_NOACTION
  export AK_AGENT_TOOL="$tool"
  ak_phone_agent_once "$tool" "$task" "$mode" || rc=$?
  if [ "$rc" = "0" ] || [ "$rc" = "2" ]; then return 0; fi
  if [ "${AK_PHONE_LAST_NOACTION:-0}" = "1" ]; then
    ak_info "این دستور در گوشی کاری نداشت — ایجنت اوبونتو انجامش می‌دهد…"
    ak_ubuntu_workspace_task "$tool" "$task" || true
  fi
  return 0
}

# One Kiya scan window from inside any ak_select menu (v4.2.1):
# listens briefly; on the wake word («Kiya»/«کیا») routes the task
# through $AK_KIYA_TASK_HANDLER. Returns: 0 handled · 3 leave menu · 1 nothing.
ak_kiya_select_scan() {
  [ "${AK_SELECT_KIYA:-0}" = "1" ] || return 1
  declare -F "${AK_KIYA_TASK_HANDLER:-}" >/dev/null 2>&1 || return 1
  local mode="" txt="" task="" rc=0
  mode="$(ak_kiya_scan_mode 2>/dev/null)" || return 1
  txt="$(ak_voice_listen "${AK_VOICE_LANG:-fa}" 3 "$mode" 2>/dev/null)" || txt=""
  [ -n "$txt" ] || return 1
  task="$(ak_kiya_wake_extract "$txt")" || return 1
  task="$(ak_trim "$task")"
  if [ -z "$task" ]; then
    if declare -F ak_voice_speak >/dev/null 2>&1; then ak_voice_speak "بله، گوش می‌دهم"; fi
    task="$(ak_voice_listen "${AK_VOICE_LANG:-fa}" 2>/dev/null)" || return 1
    task="$(ak_trim "$task")"
  fi
  [ -n "$task" ] || return 1
  printf '\n📝 %s\n' "$task"
  rc=0; "$AK_KIYA_TASK_HANDLER" "${AK_KIYA_TASK_TOOL:-opencode}" "$task" voice || rc=$?
  [ "$rc" = "3" ] && return 3
  return 0
}

# ── Voice agent loop ─────────────────────────────────────────
# ak_voice_agent_loop [TOOL]
ak_voice_agent_loop() {
  local tool="${1:-opencode}"
  ak_ubuntu_installed || ak_warn "Ubuntu missing — voice agent will use the offline local intent engine."
  ak_banner "VOICE AGENT" "🎙️ speak → 🤖 agent → 🔊 answer · brain: $tool"
  ak_voice_status
  printf '\n%sTalk after the beep. Each task is proposed as ONE phone action and needs your confirmation (Enter).%s\n' "$AK_C_DIM" "$AK_C_RESET"

  local task="" sel=""
  while true; do
    ak_select "🎙️ Voice agent" \
      "🎙️ Talk (record + transcribe)" \
      "⌨️ Type task instead" \
      "🔊 Speak test" \
      "🎧 Wake-word hands-free loop" \
      "🚪 Exit" || break
    sel="$AK_SELECTED_INDEX"
    case "$sel" in
      0)
        task="$(ak_voice_listen "${AK_VOICE_LANG:-fa}")" || task=""
        if [ -z "$task" ]; then
          ak_voice_speak "متوجه نشدم، دوباره تلاش کن"
          continue
        fi
        printf '\n📝 You said: %s\n' "$task"
        ;;
      1)
        printf 'Task: '; read -r task || break
        [ -n "$task" ] || continue
        ;;
      2)
        ak_voice_speak "سلام! من ایجنت صوتی شما هستم"
        continue ;;
      3) ak_voice_wake_loop "$tool" ;;
      4) break ;;
    esac

    ak_voice_process_task "$tool" "$task" || true
    printf '\n'
  done
}
