#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  scripts/ubuntu-packs.sh · tool packs INSIDE Ubuntu
#
#  Usage:  bash ubuntu-packs.sh <pack>
#  Packs:  essential recon web hash ctf forensics reverse
#          dev full advanced health
#
#  ⚠  Cybersecurity packs are for systems you own, CTF/lab
#     environments, or targets you have explicit permission
#     to test. The Termux-side menu already asks for an
#     "AUTHORIZED" confirmation before calling these.
# ─────────────────────────────────────────────────────────────
set -u
export DEBIAN_FRONTEND=noninteractive
PACK="${1:-health}"

step() { printf '\n\x1b[36m▶ %s\x1b[0m\n' "$*"; }
ok()   { printf '\x1b[32m[✓]\x1b[0m %s\n' "$*"; }
warn() { printf '\x1b[33m[!]\x1b[0m %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

apt_try() {
  apt-get update >/dev/null 2>&1 || true
  apt-get install -y "$@" || warn "package set partially failed: $*"
}
pipx_try() {
  have pipx || apt_try pipx
  timeout 600 pipx install "$1" </dev/null >/dev/null 2>&1 || warn "pipx install $1 failed/timed out"
}

pack_essential() {
  step "Essential security pack"
  apt_try nmap netcat-openbsd whois dnsutils traceroute curl wget jq python3 git whatweb
}
pack_recon() {
  step "Recon & network mapping pack"
  apt_try nmap netcat-openbsd whois dnsutils traceroute iproute2 net-tools whatweb wafw00f curl wget jq
  pipx_try rustscan
}
pack_web() {
  step "Web security testing pack"
  apt_try nikto sqlmap whatweb wafw00f gobuster ffuf httpie python3-pip git
  pipx_try dirsearch
}
pack_hash() {
  step "Password / hash auditing pack"
  apt_try john hashid crunch wordlists
  apt_try hashcat || warn "hashcat unavailable in this distro/proot (expected on some builds)"
}
pack_ctf() {
  step "CTF + pwn pack"
  apt_try gdb gdbserver radare2 binutils strace ltrace file xxd python3-pip python3-venv
  pipx_try pwntools
  pipx_try checksec
}
pack_forensics() {
  step "Forensics + steganography pack"
  apt_try binwalk libimage-exiftool-perl file foremost steghide imagemagick xxd ruby
  have gem && { gem install zsteg --no-document >/dev/null 2>&1 || warn "zsteg failed"; }
}
pack_reverse() {
  step "Reverse engineering pack"
  apt_try gdb gdbserver radare2 binutils strace ltrace file xxd patchelf python3-pip
  pipx_try checksec
}
pack_dev() {
  step "Developer tools pack"
  apt_try nodejs npm python3 python3-pip python3-venv pipx git gh tmux htop tree jq \
    ripgrep fd-find bat fzf figlet ruby build-essential
  have npm && timeout 600 npm install -g pnpm yarn typescript ts-node nodemon </dev/null >/dev/null 2>&1 || warn "npm globals partially failed/timed out"
}

pack_voice() {
  step "Offline voice pack (Vosk STT, Persian + English)"
  apt_try python3 python3-pip python3-venv ffmpeg unzip curl sox espeak-ng
  if [ ! -x /opt/voice-venv/bin/python ]; then
    python3 -m venv /opt/voice-venv || warn "venv creation failed"
  fi
  if [ -x /opt/voice-venv/bin/python ]; then
    timeout 600 /opt/voice-venv/bin/pip install -U pip vosk </dev/null >/dev/null 2>&1 || warn "vosk pip install failed/timed out"
  fi
  mkdir -p /root/.avid-launcher
  fetch_model() { # URL DESTDIR
    if [ ! -d "$2" ]; then
      curl -fsSL --connect-timeout 10 --max-time 600 "$1" -o /tmp/vosk-model.zip && unzip -q -o /tmp/vosk-model.zip -d /root/.avid-launcher/ \
        && mv /root/.avid-launcher/vosk-model-*/ "$2" 2>/dev/null || warn "model download failed: $2"
    fi
  }
  fetch_model "https://alphacephei.com/vosk/models/vosk-model-small-fa-0.42.zip" "/root/.avid-launcher/vosk-model-fa"
  fetch_model "https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip" "/root/.avid-launcher/vosk-model-en-us"
  if [ -x /opt/voice-venv/bin/python ] && /opt/voice-venv/bin/python -c 'import vosk' 2>/dev/null; then
    ok "Vosk voice engine ready (fa + en models)"
  else
    warn "Vosk not verified — check network and re-run: avid voice install"
  fi
}

pack_ocr() {
  step "OCR pack (tesseract — GUI agent screen reading)"
  apt_try tesseract-ocr 2>/dev/null || apt_try tesseract || warn "tesseract install failed"
  apt_try tesseract-ocr-fas 2>/dev/null || true
  if have tesseract; then ok "tesseract ready (GUI agent can read the screen)"
  else warn "tesseract not verified — network? re-run: avid cyber ocr"; fi
}

pack_capabilities() {
  step "Capability tools (agent downloads these on demand too)"
  apt_try ffmpeg imagemagick pandoc tesseract-ocr jq sqlite3 git curl wget unzip zip
  apt_try tesseract-ocr-fas 2>/dev/null || true
  timeout 600 python3 -m pip install -U --break-system-packages yt-dlp </dev/null 2>/dev/null || timeout 600 python3 -m pip install -U yt-dlp </dev/null 2>/dev/null || warn "yt-dlp install failed/timed out (agent can retry on demand)"
  ok "Capability tools ready"
}

pack_health() {
  step "Security tools present in Ubuntu"
  for t in nmap whatweb nikto sqlmap gobuster ffuf john hashid hashcat gdb radare2 \
           binwalk exiftool steghide hydra rustscan dirsearch; do
    if have "$t"; then printf '  \x1b[32m[✓]\x1b[0m %-10s %s\n' "$t" "$(command -v "$t")"
    else printf '  \x1b[2m[ ]\x1b[0m %-10s missing\n' "$t"; fi
  done
}

case "$PACK" in
  essential) pack_essential ;;
  recon)     pack_recon ;;
  web)       pack_web ;;
  hash)      pack_hash ;;
  ctf)       pack_ctf ;;
  forensics) pack_forensics ;;
  reverse)   pack_reverse ;;
  dev)       pack_dev ;;
  voice)     pack_voice ;;
  ocr)       pack_ocr ;;
  capabilities|tools) pack_capabilities ;;
  advanced)
    step "Advanced pack (lab use only)"
    apt_try hydra
    apt_try metasploit-framework || warn "metasploit-framework not available in this distro (optional)"
    ;;
  full)
    pack_essential; pack_recon; pack_web; pack_hash; pack_ctf; pack_forensics; pack_reverse
    ;;
  health) pack_health ;;
  *) echo "Unknown pack: $PACK" >&2; exit 2 ;;
esac

ok "Pack '$PACK' done."
pack_health
