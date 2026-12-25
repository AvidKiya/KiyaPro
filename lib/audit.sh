# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/audit.sh · append-only action log for the phone agent (mode 600)
#
#  Every phone/voice/agent action (allowed, blocked, denied)
#  is appended as one tab-separated line:
#    timestamp  <TAB> action <TAB> result <TAB> detail
#  View with:  kiya audit [tail|clear]
# ─────────────────────────────────────────────────────────────

[ -n "${AK_AUDIT_LOADED:-}" ] && return 0 2>/dev/null || true
AK_AUDIT_LOADED=1

ak_audit_file() { printf '%s' "$AK_DIR/audit.log"; }

# ak_audit_log ACTION RESULT DETAIL…
ak_audit_log() {
  local action="${1:-?}" result="${2:-?}"; shift 2 2>/dev/null || true
  mkdir -p "$AK_DIR" 2>/dev/null || true
  # Single-line fields: tabs/newlines in details must not forge log lines.
  local detail ts
  detail="$(printf '%s' "$*" | tr '\t\n\r' '   ')"
  action="$(printf '%s' "$action" | tr '\t\n\r' '   ')"
  result="$(printf '%s' "$result" | tr '\t\n\r' '   ')"
  ts="$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || printf '?')"
  printf '%s\t%s\t%s\t%s\n' "$ts" "$action" "$result" "$detail" >> "$(ak_audit_file)" 2>/dev/null || true
  chmod 600 "$(ak_audit_file)" 2>/dev/null || true
}

ak_audit_tail() { # [LINES]
  local n="${1:-30}" f; f="$(ak_audit_file)"
  if [ -s "$f" ]; then
    printf '\n%s📜 Agent audit log (last %s)%s\n' "$AK_C_BOLD" "$n" "$AK_C_RESET"
    tail -n "$n" "$f"
  else
    ak_info "Audit log is empty ($f) — actions will be recorded here."
  fi
}

ak_audit_clear() {
  local f; f="$(ak_audit_file)"
  : > "$f" 2>/dev/null || true
  ak_audit_log "audit" "ok" "log cleared by user"
  ak_ok "Audit log cleared."
}

# Session memory: what the user asked + what the agent did.
# (last lines are fed back into the next agent prompt as context)
ak_memory_file() { printf '%s' "$AK_DIR/memory.jsonl"; }

ak_memory_add() { # TEXT…
  mkdir -p "$AK_DIR" 2>/dev/null || true
  local ts; ts="$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || printf '?')"
  local text; text="$(printf '%s' "$*" | tr '\t\n\r' '   ')"
  printf '%s\t%s\n' "$ts" "$text" >> "$(ak_memory_file)" 2>/dev/null || true
  chmod 600 "$(ak_memory_file)" 2>/dev/null || true
}

ak_memory_context() { # prints last 5 memory lines (may be empty)
  [ -f "$(ak_memory_file)" ] && tail -n 5 "$(ak_memory_file)" 2>/dev/null || true
}
