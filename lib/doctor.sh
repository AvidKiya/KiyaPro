# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/doctor.sh · health checks (fast: filesystem-based, no logins)
# ─────────────────────────────────────────────────────────────

AK_DOC_OK=0 AK_DOC_WARN=0 AK_DOC_FAIL=0

ak_doc_result() { # STATUS(ok|warn|fail) NAME DETAIL
  case "$1" in
    ok)   AK_DOC_OK=$((AK_DOC_OK + 1));   printf '  %s● OK  %s %s— %s\n' "$AK_C_GREEN" "$AK_C_RESET" "$2" "$3" ;;
    warn) AK_DOC_WARN=$((AK_DOC_WARN + 1)); printf '  %s● WARN%s %s — %s\n' "$AK_C_YELLOW" "$AK_C_RESET" "$2" "$3" ;;
    fail) AK_DOC_FAIL=$((AK_DOC_FAIL + 1)); printf '  %s● FAIL%s %s — %s\n' "$AK_C_RED" "$AK_C_RESET" "$2" "$3" ;;
  esac
}

ak_doc_cmd() { # NAME required|optional
  local cmd="$1" level="${2:-required}"
  if ak_has "$cmd"; then
    ak_doc_result ok "$cmd" "$(command -v "$cmd")"
  elif [ "$level" = "required" ]; then
    ak_doc_result fail "$cmd" "not found — pkg install $cmd"
  else
    ak_doc_result warn "$cmd" "not found (optional)"
  fi
}

ak_doctor() {
  AK_DOC_OK=0; AK_DOC_WARN=0; AK_DOC_FAIL=0
  printf '\n%s%s%s\n' "$AK_C_BOLD" "🩺 Health Check — Kiya Launcher PRO v${AK_VERSION}" "$AK_C_RESET"

  ak_step "Termux commands"
  ak_doc_cmd pkg
  ak_doc_cmd proot-distro
  ak_doc_cmd curl required
  ak_doc_cmd git optional
  ak_doc_cmd python3 optional
  ak_doc_cmd fish optional
  ak_has fish && ak_doc_result ok "fish" "$(fish --version 2>/dev/null | head -n1)"

  ak_step "Launcher files"
  [ -f "$AK_CONFIG" ] && ak_doc_result ok "config" "$AK_CONFIG" \
                      || ak_doc_result warn "config" "missing ($AK_CONFIG) — defaults are in use"
  [ -f "$AK_DIR/scripts/launcher.sh" ] && ak_doc_result ok "launcher" "present" \
                                      || ak_doc_result fail "launcher" "missing scripts/launcher.sh"
  if [ -f "$HOME/.bashrc" ] && grep -q 'KIYA_LAUNCHER' "$HOME/.bashrc" 2>/dev/null; then
    ak_doc_result ok "bashrc hook" "launcher block found"
  else
    ak_doc_result warn "bashrc hook" "not found — run install.sh"
  fi

  ak_step "Ubuntu container"
  if ak_ubuntu_installed; then
    ak_doc_result ok "ubuntu" "installed ($(ak_ubuntu_size))"
    # AI CLIs are checked on the filesystem (no slow proot login needed)
    local _t
    for _t in mimo opencode claude codex gemini aider qwen copilot; do
      if ak_ai_present_in_ubuntu "$_t"; then
        ak_doc_result ok "ai:$_t" "installed in Ubuntu"
      else
        ak_doc_result warn "ai:$_t" "missing — kiya ai $_t"
      fi
    done
  else
    ak_doc_result warn "ubuntu" "not installed yet — menu option 3"
  fi

  ak_step "Phone control (Termux:API)"
  ak_doc_cmd termux-battery-status optional
  ak_doc_cmd termux-toast optional
  ak_doc_cmd termux-notification optional
  ak_doc_cmd termux-camera-photo optional

  ak_step "Voice"
  ak_doc_cmd termux-microphone-record optional
  ak_doc_cmd termux-tts-speak optional
  if [ -d "$(ak_ubuntu_rootfs)/root/.kiya/vosk-model-fa" ] || [ -d "$(ak_ubuntu_rootfs)/root/.avid-launcher/vosk-model-fa" ]; then
    ak_doc_result ok "vosk-fa" "offline Persian model present"
  else
    ak_doc_result warn "vosk-fa" "not installed — kiya voice install"
  fi

  ak_step "AI API provider"
  if [ -f "$AK_DIR/web/provider.py" ]; then
    ak_doc_result ok "provider" "CLI-to-API server present (kiya api)"
  else
    ak_doc_result warn "provider" "web/provider.py missing — re-run install.sh"
  fi
  if [ -f "$AK_DIR/ai.env" ]; then
    ak_doc_result ok "ai.env" "provider keys file present"
  else
    ak_doc_result warn "ai.env" "missing — kiya ai providers creates it"
  fi

  ak_step "Agent safety & Shizuku (v4)"
  if declare -F ak_audit_file >/dev/null 2>&1; then
    ak_doc_result ok "audit log" "$(ak_audit_file)"
  else
    ak_doc_result warn "audit log" "lib/audit.sh missing — re-run install.sh"
  fi
  if [ "${AK_PHONE_READONLY:-0}" = "1" ]; then
    ak_doc_result warn "readonly mode" "ON — agent can only read/report"
  else
    ak_doc_result ok "readonly mode" "off"
  fi
  ak_doc_result ok "confirm mode" "${AK_CONFIRM_MODE:-ask} (pin/fingerprint/voice enforced for agent actions)"
  if declare -F ak_rish_path >/dev/null 2>&1 && ak_rish_path >/dev/null 2>&1; then
    ak_doc_result ok "shizuku/rish" "$(ak_rish_path) — GUI agent available"
  else
    ak_doc_result warn "shizuku/rish" "not found — kiya shizuku setup (optional, unlocks GUI agent)"
  fi
  if [ -x "$HOME/.termux/boot/kiya-boot" ]; then
    ak_doc_result ok "automation" "boot hook installed"
  else
    ak_doc_result warn "automation" "not installed — kiya automation install (optional)"
  fi

  ak_step "Disk"
  local free; free="$(ak_disk_free_mb)"
  if [ "$free" -gt 500 ]; then
    ak_doc_result ok "free space" "${free} MiB available"
  elif [ "$free" -gt 0 ]; then
    ak_doc_result warn "free space" "only ${free} MiB free"
  else
    ak_doc_result warn "free space" "could not measure"
  fi

  printf '\n  %s✓ %d  ! %d  ✗ %d%s\n\n' "$AK_C_BOLD" "$AK_DOC_OK" "$AK_DOC_WARN" "$AK_DOC_FAIL" "$AK_C_RESET"
  ak_log INFO "doctor: ok=$AK_DOC_OK warn=$AK_DOC_WARN fail=$AK_DOC_FAIL"
  [ "$AK_DOC_FAIL" -eq 0 ]
}
