# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/ubuntu.sh · proot-distro wrapper (Termux side)
#
#  Design notes:
#  • "installed?" is checked on the filesystem — no slow login.
#  • Helper scripts are COPIED into the rootfs (/root/.avid-launcher/)
#    before execution, so they are always visible inside proot
#    regardless of bind-mount quirks. (Original project used huge
#    nested inline strings instead — fragile quoting.)
# ─────────────────────────────────────────────────────────────

ak_prefix_dir() {
  if [ -n "${AK_PREFIX:-}" ]; then printf '%s' "$AK_PREFIX"
  elif [ -n "${PREFIX:-}" ]; then printf '%s' "$PREFIX"
  elif [ -d "$HOME/../usr" ]; then printf '%s' "$HOME/../usr"
  else printf '%s' "$HOME/.termux-prefix"; fi
}

ak_ubuntu_rootfs() {
  # proot-distro >= 5 stores containers at containers/<name>/rootfs
  # (with a manifest.json beside it); older releases used
  # installed-rootfs/<name> (the rootfs itself). Resolve whichever
  # layout is actually present, modern preferred.
  local base distro modern legacy
  base="$(ak_prefix_dir)/var/lib/proot-distro"
  distro="${AK_UBUNTU_DISTRO:-ubuntu}"
  modern="$base/containers/$distro/rootfs"
  legacy="$base/installed-rootfs/$distro"
  if [ -d "$modern" ]; then printf '%s' "$modern"
  elif [ -d "$legacy" ]; then printf '%s' "$legacy"
  else printf '%s' "$modern"; fi
}

ak_ubuntu_installed() {
  local r; r="$(ak_ubuntu_rootfs)"
  [ -d "$r" ] && { [ -e "$r/bin/bash" ] || [ -d "$r/usr" ]; }
}

AK_UBUNTU_BIND_ARGS=()
ak_ubuntu_bind_args() {
  AK_UBUNTU_BIND_ARGS=()
  if ak_is_yes "${AK_BIND_TERMUX_HOME:-0}"; then
    AK_UBUNTU_BIND_ARGS=(--bind "$HOME:/root/termux-home")
  fi
}

ak_ubuntu_size() {
  local r; r="$(ak_ubuntu_rootfs)"
  [ -d "$r" ] || { printf '0'; return 0; }
  du -sh "$r" 2>/dev/null | awk '{print $1}'
}

# Copy scripts/*.sh into the container so they can run inside Ubuntu.
ak_ubuntu_sync_scripts() {
  local dst; dst="$(ak_ubuntu_rootfs)/root/.avid-launcher"
  ak_ubuntu_installed || return 1
  mkdir -p "$dst" || return 1
  local f
  for f in "$AK_DIR/scripts/"*.sh; do
    [ -f "$f" ] && cp "$f" "$dst/" 2>/dev/null || true
  done
  # User API keys (ai.env, chmod 600 both sides) for AI providers inside Ubuntu
  if [ -f "$AK_DIR/ai.env" ]; then
    cp "$AK_DIR/ai.env" "$dst/ai.env" 2>/dev/null && chmod 600 "$dst/ai.env" 2>/dev/null || true
  fi
  return 0
}

# ak_ubuntu_exec "shell command string" [extra env assignments are exported by caller]
ak_ubuntu_exec() {
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed yet (run the installer first)."; return 1; }
  ak_ubuntu_bind_args
  proot-distro login "${AK_UBUNTU_DISTRO}" "${AK_UBUNTU_BIND_ARGS[@]}" -- bash -lc "$*"
}

# ak_ubuntu_run_script NAME [args...]   (NAME = file in scripts/, run INSIDE ubuntu)
ak_ubuntu_run_script() {
  local name="$1"; shift
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed yet (run the installer first)."; return 1; }
  ak_ubuntu_sync_scripts || { ak_err "Cannot write into Ubuntu rootfs."; return 1; }
  ak_ubuntu_bind_args
  proot-distro login "${AK_UBUNTU_DISTRO}" "${AK_UBUNTU_BIND_ARGS[@]}" -- \
    env AK_INSTALL_MIMO="${AK_INSTALL_MIMO:-1}" \
        AK_INSTALL_OPENCODE="${AK_INSTALL_OPENCODE:-0}" \
        AK_INSTALL_CLAUDE="${AK_INSTALL_CLAUDE:-0}" \
        AK_INSTALL_CODEX="${AK_INSTALL_CODEX:-0}" \
        AK_INSTALL_GEMINI="${AK_INSTALL_GEMINI:-0}" \
        AK_INSTALL_AIDER="${AK_INSTALL_AIDER:-0}" \
        AK_INSTALL_QWEN="${AK_INSTALL_QWEN:-0}" \
        AK_INSTALL_COPILOT="${AK_INSTALL_COPILOT:-0}" \
        AK_INSTALL_FISH_OMF="${AK_INSTALL_FISH_OMF:-1}" \
        bash "/root/.avid-launcher/$name" "$@"
}


# Is an AI CLI present inside the Ubuntu rootfs? (filesystem check, no login)
# ak_ai_present_in_ubuntu mimo|opencode|claude|codex|gemini|aider|qwen|copilot
ak_ai_present_in_ubuntu() {
  local tool="$1" r rel candidates=""
  r="$(ak_ubuntu_rootfs)"
  case "$tool" in
    mimo)     candidates="root/.mimocode/bin/mimo usr/local/bin/mimo usr/bin/mimo" ;;
    opencode) candidates="root/.opencode/bin/opencode usr/local/bin/opencode usr/bin/opencode root/.local/bin/opencode" ;;
    claude)   candidates="usr/local/bin/claude usr/bin/claude root/.local/bin/claude" ;;
    codex)    candidates="usr/local/bin/codex usr/bin/codex root/.local/bin/codex" ;;
    gemini)   candidates="usr/local/bin/gemini usr/bin/gemini root/.local/bin/gemini" ;;
    aider)    candidates="root/.local/bin/aider usr/local/bin/aider usr/bin/aider" ;;
    qwen)     candidates="usr/local/bin/qwen usr/bin/qwen root/.local/bin/qwen" ;;
    copilot)  candidates="usr/local/bin/copilot usr/bin/copilot root/.local/bin/copilot" ;;
    *) return 1 ;;
  esac
  for rel in $candidates; do
    [ -x "$r/$rel" ] && return 0
  done
  return 1
}

ak_ai_tools_summary() {
  local out="" t label sep=""
  for t in mimo opencode claude codex gemini aider qwen copilot; do
    case "$t" in
      mimo) label="MiMo" ;; opencode) label="OpenCode" ;; claude) label="Claude" ;;
      codex) label="Codex" ;; gemini) label="Gemini" ;; aider) label="Aider" ;;
      qwen) label="Qwen" ;; copilot) label="Copilot" ;;
    esac
    if ak_ai_present_in_ubuntu "$t"; then out="${out}${sep}${label} ✓"; else out="${out}${sep}${label} –"; fi
    sep=" · "
  done
  printf '%s' "$out"
}

# Headless/agent command for an AI CLI. Prompt is read from a file inside
# Ubuntu (written host-side by ak_ai_run_prompt) — no quoting hazards.
# ak_ai_headless_command TOOL chat|agent [PROMPTFILE]
ak_ai_headless_command() {
  local tool="$1" mode="${2:-chat}" pf="${3:-/root/.avid-launcher/prompt.txt}"
  local pre='export PATH=/root/.mimocode/bin:/root/.opencode/bin:/usr/local/bin:$PATH; '
  local cmd=""
  case "$mode" in
    agent) pre="${pre}mkdir -p /root/agent-workspace; cd /root/agent-workspace && " ;;
  esac
  case "$tool" in
    mimo)     cmd="mimo run \"\$(cat $pf)\"" ;;
    opencode) cmd="opencode run \"\$(cat $pf)\"" ;;
    claude)   cmd="claude -p \"\$(cat $pf)\"" ;;
    codex)    cmd="codex exec \"\$(cat $pf)\"" ;;
    gemini)   cmd="gemini -p \"\$(cat $pf)\"" ;;
    aider)    cmd="aider --message \"\$(cat $pf)\" --no-auto-commits" ;;
    qwen)     cmd="qwen -p \"\$(cat $pf)\"" ;;
    copilot)  cmd="copilot -p \"\$(cat $pf)\"" ;;
    *) return 1 ;;
  esac
  if [ "$mode" = "agent" ] && [ "$tool" = "gemini" ]; then
    cmd="gemini --yolo -p \"\$(cat $pf)\""
  fi
  if [ "$mode" = "agent" ] && [ "$tool" = "aider" ]; then
    cmd="aider --message \"\$(cat $pf)\" --yes-always"
  fi
  printf '%s%s' "$pre" "$cmd"
}

# ak_ai_run_prompt TOOL chat|agent TASK
# Writes TASK (with framing) to a prompt file in the rootfs, then runs the
# tool's headless/agent command inside Ubuntu.
ak_ai_run_prompt() {
  local tool="$1" mode="$2" task="$3"
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed yet."; return 1; }
  ak_ai_present_in_ubuntu "$tool" || { ak_err "$tool is not installed in Ubuntu yet — run: avid ai $tool"; return 1; }
  local r prompt_file framing
  r="$(ak_ubuntu_rootfs)"
  mkdir -p "$r/root/.avid-launcher" "$r/root/agent-workspace" || return 1
  prompt_file="$r/root/.avid-launcher/prompt.txt"
  if [ "$mode" = "agent" ]; then
    framing="You are an autonomous agent. Work in /root/agent-workspace on the user's own device/lab. Complete the task end-to-end with your tools. If a needed tool, program or library is MISSING, install it yourself inside this Ubuntu sandbox (apt-get update && apt-get install -y PKG, python3 -m pip install PKG, or npm install -g PKG) and CONTINUE - do not stop just because a tool is missing. Verify the result (run it, or check the output file exists) before finishing. If a step needs a secret or a target outside this task scope, stop and explain instead. Answer briefly in the language of the task, and mention which tools you installed and where the output files are."
  else
    framing="You are assisting the user with a programming or authorised-lab task on their own system. Be concise and practical."
  fi
  printf '%s\n\nTask:\n%s\n' "$framing" "$task" > "$prompt_file"
  local cmd; cmd="$(ak_ai_headless_command "$tool" "$mode")" || return 1
  ak_ubuntu_exec "$cmd"
}

ak_ubuntu_shell() {
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed yet (run the installer first)."; return 1; }
  # Logo + Ubuntu system specs splash before entering (lib/logos.sh)
  declare -F ak_show_ubuntu_splash >/dev/null 2>&1 && ak_show_ubuntu_splash || true
  ak_ubuntu_bind_args
  ak_log INFO "Entering Ubuntu (fish=$AK_AUTO_FISH_AFTER_UBUNTU)"
  if ak_is_yes "${AK_AUTO_FISH_AFTER_UBUNTU:-1}"; then
    proot-distro login "${AK_UBUNTU_DISTRO}" "${AK_UBUNTU_BIND_ARGS[@]}" -- \
      bash -lc 'if command -v fish >/dev/null 2>&1; then exec fish; else exec bash; fi'
  else
    proot-distro login "${AK_UBUNTU_DISTRO}" "${AK_UBUNTU_BIND_ARGS[@]}"
  fi
}

ak_ubuntu_install() {
  ak_has proot-distro || { ak_err "proot-distro is missing: pkg install proot-distro"; return 1; }
  if ak_ubuntu_installed; then
    ak_ok "Ubuntu already installed ($(ak_ubuntu_size))."
    return 0
  fi
  ak_step "Installing Ubuntu via proot-distro (first run downloads ~200 MB)…"
  if proot-distro install "${AK_UBUNTU_DISTRO}"; then
    if ak_ubuntu_installed; then
      ak_ok "Ubuntu installed."
    else
      ak_err "proot-distro reported success, but no rootfs was found under $(ak_prefix_dir)/var/lib/proot-distro/ (containers/ or installed-rootfs/)."
      return 1
    fi
  else
    ak_err "Ubuntu installation failed."; return 1
  fi
}

ak_ubuntu_patch() {
  ak_ubuntu_installed || { ak_err "Ubuntu is not installed yet."; return 1; }
  ak_step "Patching Ubuntu: base tools + PATH fix + optional extras…"
  ak_ubuntu_run_script "ubuntu-patch.sh"
}

ak_ubuntu_remove() {
  local ans=""
  ak_warn "This deletes the whole Ubuntu container and everything inside it."
  printf 'Type REMOVE to continue: '; read -r ans || return 1
  [ "$ans" = "REMOVE" ] || { ak_info "Cancelled."; return 1; }
  proot-distro remove "${AK_UBUNTU_DISTRO}"
}

ak_ubuntu_reinstall() {
  local ans=""
  ak_warn "Reinstall = REMOVE + fresh install + patch. All Ubuntu files will be lost."
  printf 'Type REINSTALL to continue: '; read -r ans || return 1
  [ "$ans" = "REINSTALL" ] || { ak_info "Cancelled."; return 1; }
  proot-distro remove "${AK_UBUNTU_DISTRO}" >/dev/null 2>&1 || true
  ak_ubuntu_install && ak_ubuntu_patch
}

ak_ubuntu_pkg_count() {
  local sf; sf="$(ak_ubuntu_rootfs)/var/lib/dpkg/status"
  if [ -f "$sf" ]; then grep -c '^Package:' "$sf" 2>/dev/null || echo 0; else echo 0; fi
}

ak_ai_installed_count() {
  local n=0 tool
  ak_ubuntu_installed || { printf '0'; return 0; }
  for tool in mimo opencode claude codex gemini aider qwen copilot; do
    ak_ai_present_in_ubuntu "$tool" && n=$((n+1))
  done
  printf '%s' "$n"
}

# Neofetch-style spec lines for Ubuntu (used by logos/fetch + splash)
ak_ubuntu_spec_lines() {
  local osname=""; osname="$(ak_ubuntu_os_name)"
  if ak_ubuntu_installed; then
    local r; r="$(ak_ubuntu_rootfs)"
    printf 'OS: %s
' "${osname:-Ubuntu ($AK_UBUNTU_DISTRO)}"
    printf 'Host: proot-distro · %s
' "$(uname -m 2>/dev/null)"
    printf 'Kernel: %s
' "$(uname -r 2>/dev/null || echo '?')"
    printf 'Uptime: %s
' "$(ak_uptime 2>/dev/null || echo '?')"
    printf 'Packages: %s (dpkg)
' "$(ak_ubuntu_pkg_count)"
    if [ -x "$r/usr/bin/fish" ] || [ -x "$r/bin/fish" ]; then
      printf 'Shell: fish + Oh My Fish
'
    else
      printf 'Shell: bash
'
    fi
    printf 'CPU: %s cores · %s
' "$(nproc 2>/dev/null || echo '?')" "$(uname -m 2>/dev/null)"
    printf 'Memory: %s
' "$(ak_total_ram 2>/dev/null || echo '?')"
    printf 'AI CLI: %s/8 installed
' "$(ak_ai_installed_count)"
    printf 'Size: %s
' "$(ak_ubuntu_size)"
  else
    printf 'OS: Ubuntu (%s)
' "$AK_UBUNTU_DISTRO"
    printf 'Status: not installed
'
    printf 'Hint: launcher menu option 3
'
    printf 'AI CLI: 0/8 installed
'
  fi
}

ak_ubuntu_os_name() {
  local r osr; r="$(ak_ubuntu_rootfs)"; osr="$r/etc/os-release"
  if [ -f "$osr" ]; then
    sed -n 's/^PRETTY_NAME=//p' "$osr" 2>/dev/null | head -n 1 | tr -d '"'
  fi
}

ak_ubuntu_info() {
  local osname=""; osname="$(ak_ubuntu_os_name)"
  ak_system_line "Distro"  "${AK_UBUNTU_DISTRO}${osname:+ · $osname}"
  if ak_ubuntu_installed; then
    ak_system_line "Status"  "installed ✓"
    ak_system_line "Size"    "$(ak_ubuntu_size)"
    ak_system_line "Kernel"  "$(uname -r 2>/dev/null || echo '?') (host)"
    ak_system_line "Arch"    "$(uname -m 2>/dev/null || echo '?')"
    local r; r="$(ak_ubuntu_rootfs)"
    if [ -x "$r/usr/bin/fish" ] || [ -x "$r/bin/fish" ]; then
      ak_system_line "Shell" "fish (+ Oh My Fish/batman)"
    else
      ak_system_line "Shell" "bash"
    fi
    ak_system_line "AI CLI"  "$(ak_ai_tools_summary)"
  else
    ak_system_line "Status"  "not installed"
  fi
  ak_system_line "Rootfs"  "$(ak_ubuntu_rootfs)"
  ak_system_line "Bind ~/" "$(ak_is_yes "${AK_BIND_TERMUX_HOME:-0}" && echo 'on → /root/termux-home' || echo 'off')"
}
