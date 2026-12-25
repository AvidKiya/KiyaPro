# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/capabilities.sh · on-demand tool installer + Ubuntu task runner
#
#  The agent contract (v4.1+): if a task needs a tool that is not
#  installed, the agent downloads/installs it INSIDE the Ubuntu
#  sandbox (apt / pip / npm) and continues the task. Nothing is
#  installed on the Termux/Android side by the agent, every
#  capability install is audit-logged, and phone-side actions
#  still go through the confirmation gate in lib/phone.sh.
#
#  Registry:
#    ak_capability_install NAME | python:PKG | npm:PKG | apt:PKG
# ─────────────────────────────────────────────────────────────

[ -n "${AK_CAPABILITIES_LOADED:-}" ] && return 0 2>/dev/null || true
AK_CAPABILITIES_LOADED=1

# Print the inside-Ubuntu shell command for a capability (no execution).
# Returns 1 for unknown/invalid names (package names are validated).
ak_capability_install_cmd() { # NAME
  local name="$1" pkg="" re=""
  case "$name" in
    yt-dlp)      printf 'python3 -m pip install -U --break-system-packages yt-dlp 2>/dev/null || python3 -m pip install -U yt-dlp || pip3 install -U yt-dlp' ;;
    ffmpeg)      printf 'apt-get update && apt-get install -y ffmpeg' ;;
    imagemagick) printf 'apt-get update && apt-get install -y imagemagick' ;;
    pandoc)      printf 'apt-get update && apt-get install -y pandoc' ;;
    tesseract|ocr) printf 'apt-get update && apt-get install -y tesseract-ocr || apt-get install -y tesseract; apt-get install -y tesseract-ocr-fas 2>/dev/null || true' ;;
    jq)          printf 'apt-get update && apt-get install -y jq' ;;
    sqlite3)     printf 'apt-get update && apt-get install -y sqlite3' ;;
    git)         printf 'apt-get update && apt-get install -y git' ;;
    nmap)        printf 'apt-get update && apt-get install -y nmap' ;;
    sqlmap)      printf 'apt-get update && apt-get install -y sqlmap' ;;
    whatweb)     printf 'apt-get update && apt-get install -y whatweb' ;;
    exiftool)    printf 'apt-get update && apt-get install -y libimage-exiftool-perl' ;;
    john)        printf 'apt-get update && apt-get install -y john' ;;
    hashcat)     printf 'apt-get update && apt-get install -y hashcat' ;;
    gdb)         printf 'apt-get update && apt-get install -y gdb' ;;
    binwalk)     printf 'apt-get update && apt-get install -y binwalk' ;;
    steghide)    printf 'apt-get update && apt-get install -y steghide' ;;
    chromium)    printf 'apt-get update && apt-get install -y chromium || apt-get install -y chromium-browser' ;;
    python:*)
      pkg="${name#python:}"; re='^[A-Za-z0-9][A-Za-z0-9._-]*$'
      [[ $pkg =~ $re ]] || return 1
      printf 'python3 -m pip install -U --break-system-packages "%s" 2>/dev/null || python3 -m pip install -U "%s"' "$pkg" "$pkg" ;;
    npm:*)
      pkg="${name#npm:}"; re='^(@[a-z0-9][a-z0-9._-]*/)?[a-z0-9][a-z0-9._-]*$'
      [[ $pkg =~ $re ]] || return 1
      printf 'npm install -g "%s"' "$pkg" ;;
    apt:*)
      pkg="${name#apt:}"; re='^[a-z0-9][a-z0-9.+-]*$'
      [[ $pkg =~ $re ]] || return 1
      printf 'apt-get update && apt-get install -y "%s"' "$pkg" ;;
    *) return 1 ;;
  esac
}

ak_capability_list() {
  printf '%s\n' "yt-dlp ffmpeg imagemagick pandoc tesseract jq sqlite3 git nmap sqlmap whatweb exiftool john hashcat gdb binwalk steghide chromium" \
    "python:<pip-package>  npm:<npm-package>  apt:<debian-package>"
}

# Install one capability inside Ubuntu (audit-logged).
ak_capability_install() { # NAME
  local name="$1" cmd=""
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed yet (capabilities live there)."; return 1; }
  cmd="$(ak_capability_install_cmd "$name")" || {
    ak_err "Unknown capability: $name"
    printf '  Available: %s\n' "$(ak_capability_list | tr '\n' ' ')"
    return 2
  }
  ak_info "Installing capability '$name' inside Ubuntu (one-time)…"
  if ak_ubuntu_exec "$cmd"; then
    if declare -F ak_audit_log >/dev/null 2>&1; then ak_audit_log "capability" "ok" "$name"; fi
    ak_ok "Capability ready: $name"
    return 0
  fi
  if declare -F ak_audit_log >/dev/null 2>&1; then ak_audit_log "capability" "fail" "$name"; fi
  ak_err "Capability install failed: $name (network? try again)"
  return 1
}

# Keyword scan: install the tools a task will probably need.
ak_capability_ensure_for_task() { # TASK
  local task="$1" c=""
  case "$task" in *youtube*|*YouTube*|*یوتیوب*|*yt-dlp*) c="$c yt-dlp" ;; esac
  case "$task" in *ffmpeg*|*ویت*|*video*|*ویدیو*|*audio*|*آدیو*|*صوت*) [ -n "$c" ] || c="ffmpeg" ;; esac
  case "$task" in *pdf*|*docx*|*pandoc*) c="$c pandoc" ;; esac
  case "$task" in *ocr*|*OCR*|*"از عکس متن"*|*"متن از عکس"*) c="$c tesseract" ;; esac
  case "$task" in *imagemagick*|*merge*images*|*"ادغام عکس"*|*"چسباندن عکس"*) c="$c imagemagick" ;; esac
  case "$task" in *nmap*|*پورت*|*"اسکن شبکه"*) c="$c nmap" ;; esac
  case "$task" in *sqlmap*) c="$c sqlmap" ;; esac
  local one
  for one in $c; do
    ak_capability_install "$one" || ak_warn "Could not install $one — the agent was told to install tools itself if needed."
  done
  return 0
}

# Run ANY natural-language task in the Ubuntu agent workspace.
# The brain (AI CLI) is instructed to install missing tools itself,
# verify its work, and finish the job. ak_ubuntu_workspace_task TOOL TASK
ak_ubuntu_workspace_task() {
  local tool="${1:-opencode}" task="${2:-}"
  [ -n "$task" ] || { ak_err "Usage: ak_ubuntu_workspace_task TOOL TASK"; return 2; }
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed yet — run: kiya setup"; return 1; }
  if ! ak_ai_present_in_ubuntu "$tool" 2>/dev/null; then
    local t picked=""
    for t in opencode mimo copilot gemini qwen codex aider claude; do
      if ak_ai_present_in_ubuntu "$t" 2>/dev/null; then picked="$t"; break; fi
    done
    if [ -z "$picked" ]; then
      ak_err "No AI CLI installed in Ubuntu yet — run: kiya setup  (or: kiya ai opencode)"
      return 1
    fi
    ak_info "Brain '$tool' not installed — using installed brain: $picked"
    tool="$picked"
  fi
  if declare -F ak_memory_add >/dev/null 2>&1; then ak_memory_add "ubuntu-task ($tool): $task"; fi
  if declare -F ak_audit_log >/dev/null 2>&1; then ak_audit_log "ubuntu_task" "start" "$tool: $task"; fi
  ak_capability_ensure_for_task "$task" || true
  ak_banner "UBUNTU AGENT TASK" "brain: $tool · workspace: /root/agent-workspace"
  printf '%s\n\n' "$task"
  ak_ai_run_prompt "$tool" agent "$task"
  local rc=$?
  if declare -F ak_audit_log >/dev/null 2>&1; then ak_audit_log "ubuntu_task" "done rc=$rc" "$task"; fi
  return $rc
}
