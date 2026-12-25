#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  scripts/ubuntu-patch.sh · runs INSIDE Ubuntu (as root)
#
#  Copied to /root/.kiya/ by lib/ubuntu.sh, then:
#    proot-distro login ubuntu -- bash /root/.kiya/ubuntu-patch.sh
#
#  Optional features are driven by env vars (set from Termux config):
#    AK_INSTALL_MIMO=1  AK_INSTALL_OPENCODE=0  AK_INSTALL_CLAUDE=0
#    AK_INSTALL_CODEX=0 AK_INSTALL_GEMINI=0  AK_INSTALL_AIDER=0
#    AK_INSTALL_QWEN=0  AK_INSTALL_COPILOT=0  AK_INSTALL_FISH_OMF=1
#  This script is intentionally standalone (no Termux libs inside).
# ─────────────────────────────────────────────────────────────
set -u
export DEBIAN_FRONTEND=noninteractive

# v4.4.9 rename migration: /root/.avid-launcher -> /root/.kiya (runs once;
# moves Vosk models, prompt files and ai.env — nothing re-downloaded)
if [ -d /root/.avid-launcher ]; then
  mkdir -p /root/.kiya
  for _kf in /root/.avid-launcher/* /root/.avid-launcher/.[!.]*; do
    [ -e "$_kf" ] || continue
    mv "$_kf" /root/.kiya/ 2>/dev/null || true
  done
  rmdir /root/.avid-launcher 2>/dev/null || true
fi


FAILURES=0
step() { printf '\n\x1b[36m▶ %s\x1b[0m\n' "$*"; }
ok()   { printf '\x1b[32m[✓]\x1b[0m %s\n' "$*"; }
warn() { printf '\x1b[33m[!]\x1b[0m %s\n' "$*"; }
err()  { printf '\x1b[31m[x]\x1b[0m %s\n' "$*" >&2; FAILURES=$((FAILURES + 1)); }

have() { command -v "$1" >/dev/null 2>&1; }

apt_try() { # apt_try pkg...
  apt-get install -y "$@" || warn "some packages failed: $*"
}

# run_bounded SECONDS LABEL CMD... — network install with a visible
# heartbeat instead of silence: updates elapsed time every 10s,
# kills at SECONDS, shows the log tail on failure/timeout.
run_bounded() {
  local secs="$1" label="$2"; shift 2
  local log pid elapsed rc
  log="$(mktemp)"
  "$@" >"$log" 2>&1 &
  pid=$!
  elapsed=0
  printf '  … %s (0s)\r' "$label"
  while kill -0 "$pid" 2>/dev/null; do
    sleep 2
    elapsed=$((elapsed + 2))
    if [ "$elapsed" -ge "$secs" ]; then
      kill "$pid" 2>/dev/null
      sleep 2
      kill -9 "$pid" 2>/dev/null
      wait "$pid" 2>/dev/null
      printf '\r\033[K'
      warn "$label timed out after ${secs}s — skipped (re-run setup to retry)"
      tail -n 5 "$log" 2>/dev/null | sed 's/^/    /'
      rm -f "$log"
      return 124
    fi
    if [ $((elapsed % 10)) -eq 0 ]; then
      printf '  … %s (%ss)\r' "$label" "$elapsed"
    fi
  done
  wait "$pid"; rc=$?
  printf '\r\033[K'
  if [ "$rc" = "0" ]; then
    ok "$label done (${elapsed}s)"
  else
    warn "$label failed (rc=$rc, ${elapsed}s) — last output:"
    tail -n 8 "$log" 2>/dev/null | sed 's/^/    /'
  fi
  rm -f "$log"
  return "$rc"
}

# ── 1 · Base system ──────────────────────────────────────────
step "Updating package lists"
apt-get update || err "apt-get update failed — check network/DNS inside Ubuntu"

step "Installing base + development tools"
apt_try bash curl wget git nano ca-certificates sudo \
  ruby ruby-dev python3 python3-pip python3-venv python3-dev pipx \
  build-essential gcc g++ make cmake pkg-config patch \
  procps util-linux coreutils findutils grep sed gawk \
  tar gzip unzip xz-utils iproute2 net-tools dnsutils openssl \
  locales sqlite3 jq ripgrep fd-find htop tree

step "Locale: C.UTF-8"
locale-gen C.UTF-8 >/dev/null 2>&1 || warn "locale-gen failed (non-fatal)"
export LANG=C.UTF-8 LC_ALL=C.UTF-8

# ── 2 · PATH patch (idempotent) ──────────────────────────────
step "Applying PATH patch (/etc/profile.d/kiya-launcher.sh)"
mkdir -p /etc/profile.d /root/.config/fish/conf.d
cat > /etc/profile.d/kiya-launcher.sh <<'EOF'
# >>> KIYA_LAUNCHER_PATH >>>
export PATH="/root/.mimocode/bin:/root/.opencode/bin:/root/.npm-global/bin:/root/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
# Load user AI provider keys (OPENAI_API_KEY, OPENAI_BASE_URL, ...) if present
if [ -f /root/.kiya/ai.env ]; then
  while IFS='=' read -r _ak_k _ak_v; do
    case "$_ak_k" in ''|'#'*|export\ *) continue ;; esac
    export "$_ak_k=$_ak_v"
  done < /root/.kiya/ai.env
fi
# <<< KIYA_LAUNCHER_PATH <<<
EOF
chmod +x /etc/profile.d/kiya-launcher.sh
# v4.4.9 rename cleanup: old profile hook + old .bashrc block
rm -f /etc/profile.d/avid-launcher.sh /root/.config/fish/conf.d/avid-launcher-path.fish 2>/dev/null || true
if grep -Fxq '# >>> AVID_LAUNCHER_PATH >>>' /root/.bashrc 2>/dev/null; then
  _tmp="$(mktemp)"
  awk '$0=="# >>> AVID_LAUNCHER_PATH >>>"{skip=1;next} $0=="# <<< AVID_LAUNCHER_PATH <<<"{skip=0;next} !skip{print}' /root/.bashrc > "$_tmp" \
    && cat "$_tmp" > /root/.bashrc
  rm -f "$_tmp"
fi
touch /root/.bashrc
grep -q 'KIYA_LAUNCHER_PATH' /root/.bashrc 2>/dev/null || \
  printf '\n# >>> KIYA_LAUNCHER_PATH >>>\n[ -f /etc/profile.d/kiya-launcher.sh ] && . /etc/profile.d/kiya-launcher.sh\n# <<< KIYA_LAUNCHER_PATH <<<\n' >> /root/.bashrc
cat > /root/.config/fish/conf.d/kiya-launcher-path.fish <<'EOF'
# >>> KIYA_LAUNCHER_PATH >>>
set -gx PATH /root/.mimocode/bin /root/.opencode/bin /root/.npm-global/bin /root/.local/bin /usr/local/sbin /usr/local/bin /usr/sbin /usr/bin /sbin /bin $PATH
set -gx LANG C.UTF-8
set -gx LC_ALL C.UTF-8
# <<< KIYA_LAUNCHER_PATH <<<
EOF
# shellcheck disable=SC1091
. /etc/profile.d/kiya-launcher.sh

# ── 3 · Node.js ≥ 20 (required by MiMo / Claude / Gemini) ───
step "Checking Node.js version"
NODE_MAJOR=""
have node && NODE_MAJOR="$(node -v 2>/dev/null | sed 's/^v//' | cut -d. -f1)"
if [ -z "$NODE_MAJOR" ] || [ "$NODE_MAJOR" -lt 20 ] 2>/dev/null; then
  warn "Node.js ${NODE_MAJOR:-missing} is too old — installing Node 22 (NodeSource)"
  if have curl; then
    run_bounded 300 "NodeSource setup" bash -c 'curl -fsSL --connect-timeout 10 --max-time 120 https://deb.nodesource.com/setup_22.x | bash -s' </dev/null || \
      warn "NodeSource setup failed — falling back to distro nodejs"
  fi
  apt_try nodejs npm
else
  ok "Node.js $(node -v) is new enough"
fi
# Node alone is not enough: npm must exist INSIDE Ubuntu too.
# (proot PATH can leak Termux's node binary, whose npm symlink then
# resolves into the Ubuntu rootfs and is broken — every npm-based
# AI installer would fail. Install it via apt as the fallback route.)
if ! have npm; then
  warn "npm not found inside Ubuntu — installing nodejs+npm via apt"
  apt_try nodejs npm
fi
# npm@latest needs node ^22.22.2 / ^24.15 / >=26 — on 22.22.1 it dies with
# an engine error; npm@11 (node >=22.9 or ^20.17) is the safe fallback.
if have npm; then
  run_bounded 300 "npm self-update" npm install -g npm@latest </dev/null || \
    run_bounded 300 "npm self-update (npm@11)" npm install -g npm@11 </dev/null || \
    warn "npm self-update failed (non-fatal — the installed npm still works)"
fi

# ── 4 · lolcat (optional, cosmetic) ──────────────────────────
if ! have lolcat && have gem; then
  step "Installing lolcat (optional colours)"
  run_bounded 180 "lolcat" gem install lolcat --no-document </dev/null || warn "lolcat install failed (optional)"
fi

# ── 5 · fish + Oh My Fish + batman (optional) ────────────────
if [ "${AK_INSTALL_FISH_OMF:-1}" = "1" ]; then
  step "fish + Oh My Fish + batman theme"
  have fish || apt_try fish
  if have fish; then
    # Bounded + non-interactive: this cosmetic step must NEVER hang
    # the whole setup when GitHub/the network stalls. On timeout it
    # is skipped (warn/true) and the patch continues with the AI tools.
    if ! fish -c 'type -q omf' </dev/null 2>/dev/null; then
      run_bounded 90 "Oh My Fish" bash -c 'curl -fsSL --connect-timeout 10 --max-time 30 https://raw.githubusercontent.com/oh-my-fish/oh-my-fish/master/bin/install | fish' </dev/null || true
      if ! fish -c 'type -q omf' </dev/null 2>/dev/null; then
        warn "Oh My Fish: primary source failed — trying github.com fallback"
        run_bounded 90 "Oh My Fish (fallback)" bash -c 'curl -fsSL --connect-timeout 10 --max-time 30 https://github.com/oh-my-fish/oh-my-fish/raw/master/bin/install | fish' </dev/null || \
          warn "Oh My Fish install failed/timed out on both routes (fish itself is installed)"
      fi
    fi
    run_bounded 90 "batman theme" fish -c 'omf install batman' </dev/null || true
    if timeout 30 fish -c 'omf theme batman' </dev/null >/dev/null 2>&1 || timeout 30 fish -c 'omf batman' </dev/null >/dev/null 2>&1; then
      ok "batman theme active ✓"
    else
      warn "batman theme not activated — retry anytime inside Ubuntu: fish -c 'omf theme batman'"
    fi
    ok "fish theme step done (optional; failures above are non-fatal)"
  fi
fi

# ── 6 · AI CLI tools (each optional, gated by AK_INSTALL_*) ──
export PATH="/root/.mimocode/bin:/root/.opencode/bin:/root/.npm-global/bin:/root/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"

fix_mimo_path() {
  export PATH="/root/.mimocode/bin:/root/.opencode/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
  if [ -x /root/.mimocode/bin/mimo ]; then
    ln -sf /root/.mimocode/bin/mimo /usr/local/bin/mimo 2>/dev/null || true
  fi
}

fix_opencode_path() {
  export PATH="/root/.opencode/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
  if [ -x /root/.opencode/bin/opencode ]; then
    ln -sf /root/.opencode/bin/opencode /usr/local/bin/opencode 2>/dev/null || true
  fi
}

# Generic npm-based AI CLI: ai_npm_install FLAG NPM_PACKAGE BINARY LABEL
ai_npm_install() {
  [ "$1" = "1" ] || return 0
  step "$4"
  if ! have npm; then
    warn "npm missing inside Ubuntu — installing via apt first"
    apt_try nodejs npm
  fi
  if ! run_bounded 600 "$4" npm install -g "$2" </dev/null; then
    warn "$4: primary npm registry failed — retrying via mirror (npmmirror)"
    run_bounded 300 "$4 (mirror)" npm install -g "$2" --registry https://registry.npmmirror.com </dev/null || \
      err "$4 install failed/timed out on all routes (npm: $2)"
  fi
  have "$3" && ok "$3 → $(command -v "$3")" || warn "$3 not on PATH yet"
}

if [ "${AK_INSTALL_MIMO:-1}" = "1" ]; then
  step "MiMo Code"
  run_bounded 300 "MiMo installer" bash -c 'curl -fsSL --connect-timeout 10 --max-time 120 https://mimo.xiaomi.com/install | bash' </dev/null || \
    warn "official MiMo installer failed — trying npm fallback"
  fix_mimo_path
  if ! have mimo; then
    run_bounded 600 "MiMo (npm)" npm install -g @mimo-ai/cli </dev/null || err "MiMo install failed/timed out"
    fix_mimo_path
  fi
  have mimo && ok "mimo → $(command -v mimo)" || warn "mimo not on PATH yet"
fi

if [ "${AK_INSTALL_OPENCODE:-0}" = "1" ]; then
  step "OpenCode"
  run_bounded 300 "OpenCode installer" bash -c 'curl -fsSL --connect-timeout 10 --max-time 120 https://opencode.ai/install | bash' </dev/null || \
    warn "official OpenCode installer failed — trying npm fallback"
  fix_opencode_path
  if ! have opencode; then
    run_bounded 600 "OpenCode (npm)" npm install -g opencode-ai </dev/null || err "OpenCode install failed/timed out"
    fix_opencode_path
  fi
  have opencode && ok "opencode → $(command -v opencode)" || warn "opencode not on PATH yet"
fi

# OpenAI-compatible provider for OpenCode from ai.env (only if no config yet)
if have opencode && [ -f /root/.kiya/ai.env ] && [ ! -f /root/.config/opencode/opencode.json ]; then
  mkdir -p /root/.config/opencode
  cat > /root/.config/opencode/opencode.json <<'EOF_JSON'
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "custom-openai": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Custom OpenAI-compatible (ai.env)",
      "options": {
        "baseURL": "{env:OPENAI_BASE_URL}",
        "apiKey": "{env:OPENAI_API_KEY}"
      },
      "models": { "gpt-4o-mini": { "name": "GPT-4o Mini (custom — edit me)" } }
    }
  }
}
EOF_JSON
  ok "OpenCode custom provider config created — set OPENAI_BASE_URL/OPENAI_API_KEY in ai.env, model: custom-openai/gpt-4o-mini"
fi

ai_npm_install "${AK_INSTALL_CLAUDE:-0}"  "@anthropic-ai/claude-code" claude   "Claude Code (Anthropic)"
ai_npm_install "${AK_INSTALL_CODEX:-0}"   "@openai/codex"             codex    "Codex — OpenAI GPT CLI"
ai_npm_install "${AK_INSTALL_GEMINI:-0}"  "@google/gemini-cli"        gemini   "Gemini CLI (Google)"
ai_npm_install "${AK_INSTALL_QWEN:-0}"    "@qwen-code/qwen-code"      qwen     "Qwen Code (Alibaba)"
ai_npm_install "${AK_INSTALL_COPILOT:-0}" "@github/copilot"           copilot  "GitHub Copilot CLI"

if [ "${AK_INSTALL_AIDER:-0}" = "1" ]; then
  step "Aider"
  have pipx || apt_try pipx
  export PATH="$HOME/.local/bin:$PATH"
  if ! have aider; then
    run_bounded 600 "Aider (pipx)" pipx install aider-chat </dev/null || \
    run_bounded 600 "Aider (pip)" pip install --user --break-system-packages aider-chat </dev/null || \
      { warn "Aider: direct PyPI failed — retrying via mirror (aliyun)"; \
        run_bounded 600 "Aider (pip mirror)" pip install --user --break-system-packages -i https://mirrors.aliyun.com/pypi/simple/ --trusted-host mirrors.aliyun.com aider-chat </dev/null || true; }
  fi
  if ! have aider; then
    # A stale/half-finished pipx venv makes `pipx install` exit 0 with
    # "already installed" while no binary exists — clear it and force.
    warn "Aider: binary missing after install — clearing stale pipx venv and forcing reinstall"
    run_bounded 120 "Aider (pipx cleanup)" pipx uninstall aider-chat </dev/null || true
    run_bounded 600 "Aider (pipx force)" pipx install --force aider-chat </dev/null || \
    run_bounded 600 "Aider (pip mirror)" pip install --user --break-system-packages -i https://mirrors.aliyun.com/pypi/simple/ --trusted-host mirrors.aliyun.com aider-chat </dev/null || true
  fi
  have aider && ok "aider → $(command -v aider)" || err "Aider install failed/timed out (all routes)"
fi

# ── 7 · Summary ──────────────────────────────────────────────
step "Verification inside Ubuntu"
for t in bash fish curl git python3 node npm gcc make mimo opencode claude codex gemini qwen copilot aider lolcat; do
  if have "$t"; then printf '  \x1b[32m[✓]\x1b[0m %-10s %s\n' "$t" "$(command -v "$t")"
  else printf '  \x1b[2m[ ]\x1b[0m %-10s not installed\n' "$t"; fi
done

if [ "$FAILURES" -gt 0 ]; then
  warn "Patch finished with $FAILURES failure(s) — see messages above."
  exit 1
fi
ok "Ubuntu patch complete."
exit 0
