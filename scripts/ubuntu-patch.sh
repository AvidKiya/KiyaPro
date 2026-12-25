#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  scripts/ubuntu-patch.sh · runs INSIDE Ubuntu (as root)
#
#  Copied to /root/.avid-launcher/ by lib/ubuntu.sh, then:
#    proot-distro login ubuntu -- bash /root/.avid-launcher/ubuntu-patch.sh
#
#  Optional features are driven by env vars (set from Termux config):
#    AK_INSTALL_MIMO=1  AK_INSTALL_OPENCODE=0  AK_INSTALL_CLAUDE=0
#    AK_INSTALL_CODEX=0 AK_INSTALL_GEMINI=0  AK_INSTALL_AIDER=0
#    AK_INSTALL_QWEN=0  AK_INSTALL_COPILOT=0  AK_INSTALL_FISH_OMF=1
#  This script is intentionally standalone (no Termux libs inside).
# ─────────────────────────────────────────────────────────────
set -u
export DEBIAN_FRONTEND=noninteractive

FAILURES=0
step() { printf '\n\x1b[36m▶ %s\x1b[0m\n' "$*"; }
ok()   { printf '\x1b[32m[✓]\x1b[0m %s\n' "$*"; }
warn() { printf '\x1b[33m[!]\x1b[0m %s\n' "$*"; }
err()  { printf '\x1b[31m[x]\x1b[0m %s\n' "$*" >&2; FAILURES=$((FAILURES + 1)); }

have() { command -v "$1" >/dev/null 2>&1; }

apt_try() { # apt_try pkg...
  apt-get install -y "$@" || warn "some packages failed: $*"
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
step "Applying PATH patch (/etc/profile.d/avid-launcher.sh)"
mkdir -p /etc/profile.d /root/.config/fish/conf.d
cat > /etc/profile.d/avid-launcher.sh <<'EOF'
# >>> AVID_LAUNCHER_PATH >>>
export PATH="/root/.mimocode/bin:/root/.opencode/bin:/root/.npm-global/bin:/root/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
# Load user AI provider keys (OPENAI_API_KEY, OPENAI_BASE_URL, ...) if present
if [ -f /root/.avid-launcher/ai.env ]; then
  while IFS='=' read -r _ak_k _ak_v; do
    case "$_ak_k" in ''|'#'*|export\ *) continue ;; esac
    export "$_ak_k=$_ak_v"
  done < /root/.avid-launcher/ai.env
fi
# <<< AVID_LAUNCHER_PATH <<<
EOF
chmod +x /etc/profile.d/avid-launcher.sh
touch /root/.bashrc
grep -q 'AVID_LAUNCHER_PATH' /root/.bashrc 2>/dev/null || \
  printf '\n# >>> AVID_LAUNCHER_PATH >>>\n[ -f /etc/profile.d/avid-launcher.sh ] && . /etc/profile.d/avid-launcher.sh\n# <<< AVID_LAUNCHER_PATH <<<\n' >> /root/.bashrc
cat > /root/.config/fish/conf.d/avid-launcher-path.fish <<'EOF'
# >>> AVID_LAUNCHER_PATH >>>
set -gx PATH /root/.mimocode/bin /root/.opencode/bin /root/.npm-global/bin /root/.local/bin /usr/local/sbin /usr/local/bin /usr/sbin /usr/bin /sbin /bin $PATH
set -gx LANG C.UTF-8
set -gx LC_ALL C.UTF-8
# <<< AVID_LAUNCHER_PATH <<<
EOF
# shellcheck disable=SC1091
. /etc/profile.d/avid-launcher.sh

# ── 3 · Node.js ≥ 20 (required by MiMo / Claude / Gemini) ───
step "Checking Node.js version"
NODE_MAJOR=""
have node && NODE_MAJOR="$(node -v 2>/dev/null | sed 's/^v//' | cut -d. -f1)"
if [ -z "$NODE_MAJOR" ] || [ "$NODE_MAJOR" -lt 20 ] 2>/dev/null; then
  warn "Node.js ${NODE_MAJOR:-missing} is too old — installing Node 22 (NodeSource)"
  if have curl; then
    curl -fsSL https://deb.nodesource.com/setup_22.x | bash - >/dev/null 2>&1 || \
      warn "NodeSource setup failed — falling back to distro nodejs"
  fi
  apt_try nodejs npm
else
  ok "Node.js $(node -v) is new enough"
fi
have npm && timeout 300 npm install -g npm@latest </dev/null >/dev/null 2>&1 || true

# ── 4 · lolcat (optional, cosmetic) ──────────────────────────
if ! have lolcat && have gem; then
  step "Installing lolcat (optional colours)"
  timeout 180 gem install lolcat --no-document </dev/null >/dev/null 2>&1 || warn "lolcat install failed (optional)"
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
      curl -fsSL --connect-timeout 10 --max-time 30 https://raw.githubusercontent.com/oh-my-fish/oh-my-fish/master/bin/install \
        | timeout 90 fish >/dev/null 2>&1 || \
        warn "Oh My Fish install failed/timed out (fish itself is installed)"
    fi
    timeout 90 fish -c 'omf install batman' </dev/null >/dev/null 2>&1 || true
    timeout 30 fish -c 'omf theme batman' </dev/null >/dev/null 2>&1 || \
      timeout 30 fish -c 'omf batman' </dev/null >/dev/null 2>&1 || warn "batman theme not activated"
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
  timeout 600 npm install -g "$2" </dev/null >/dev/null 2>&1 || err "$4 install failed/timed out (npm: $2)"
  have "$3" && ok "$3 → $(command -v "$3")" || warn "$3 not on PATH yet"
}

if [ "${AK_INSTALL_MIMO:-1}" = "1" ]; then
  step "MiMo Code"
  curl -fsSL --connect-timeout 10 --max-time 120 https://mimo.xiaomi.com/install | timeout 300 bash >/dev/null 2>&1 || \
    warn "official MiMo installer failed — trying npm fallback"
  fix_mimo_path
  if ! have mimo; then
    timeout 600 npm install -g @mimo-ai/cli </dev/null >/dev/null 2>&1 || err "MiMo install failed/timed out"
    fix_mimo_path
  fi
  have mimo && ok "mimo → $(command -v mimo)" || warn "mimo not on PATH yet"
fi

if [ "${AK_INSTALL_OPENCODE:-0}" = "1" ]; then
  step "OpenCode"
  curl -fsSL --connect-timeout 10 --max-time 120 https://opencode.ai/install | timeout 300 bash >/dev/null 2>&1 || \
    warn "official OpenCode installer failed — trying npm fallback"
  fix_opencode_path
  if ! have opencode; then
    timeout 600 npm install -g opencode-ai </dev/null >/dev/null 2>&1 || err "OpenCode install failed/timed out"
    fix_opencode_path
  fi
  have opencode && ok "opencode → $(command -v opencode)" || warn "opencode not on PATH yet"
fi

# OpenAI-compatible provider for OpenCode from ai.env (only if no config yet)
if have opencode && [ -f /root/.avid-launcher/ai.env ] && [ ! -f /root/.config/opencode/opencode.json ]; then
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
  timeout 600 pipx install aider-chat </dev/null >/dev/null 2>&1 || timeout 600 pipx upgrade aider-chat </dev/null >/dev/null 2>&1 || \
    { timeout 600 pip install --user --break-system-packages aider-chat </dev/null >/dev/null 2>&1 || err "Aider install failed/timed out"; }
  export PATH="$HOME/.local/bin:$PATH"
  have aider && ok "aider → $(command -v aider)"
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
