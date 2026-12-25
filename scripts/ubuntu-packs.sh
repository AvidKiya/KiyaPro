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
pipx_try() {
  have pipx || apt_try pipx
  export PATH="$HOME/.local/bin:$PATH"
  if ! have "$1"; then
    run_bounded 600 "pipx $1" pipx install "$1" </dev/null || \
      { warn "pipx $1: retrying via PyPI mirror (aliyun)"; \
        run_bounded 600 "pipx $1 (mirror)" pipx install "$1" --pip-args="-i https://mirrors.aliyun.com/pypi/simple/ --trusted-host mirrors.aliyun.com" </dev/null || true; }
  fi
  if ! have "$1"; then
    # stale/half-finished venv: pipx exits 0 ("already installed") with no binary
    warn "pipx $1: binary missing after install — forcing reinstall"
    run_bounded 120 "pipx $1 (cleanup)" pipx uninstall "$1" </dev/null || true
    run_bounded 600 "pipx $1 (force)" pipx install --force "$1" </dev/null || \
      run_bounded 600 "pipx $1 (force mirror)" pipx install --force "$1" --pip-args="-i https://mirrors.aliyun.com/pypi/simple/ --trusted-host mirrors.aliyun.com" </dev/null || true
  fi
  have "$1" || warn "pipx install $1 failed/timed out (all routes)"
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
  have npm && run_bounded 600 "npm globals" npm install -g pnpm yarn typescript ts-node nodemon </dev/null || warn "npm globals partially failed/timed out"
}

pack_voice() {
  step "Offline voice pack (Vosk STT, Persian + English)"
  apt_try python3 python3-pip python3-venv ffmpeg unzip curl sox espeak-ng
  if [ ! -x /opt/voice-venv/bin/python ]; then
    python3 -m venv /opt/voice-venv || warn "venv creation failed"
  fi
  if [ -x /opt/voice-venv/bin/python ]; then
    run_bounded 600 "Vosk pip" /opt/voice-venv/bin/pip install -U pip vosk </dev/null || warn "vosk pip install failed/timed out"
  fi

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
  mkdir -p /root/.kiya
  fetch_model() { # URL DESTDIR EXTRACTED_DIR
    [ -f "$2/conf/mfcc.conf" ] && return 0
    local ok_dl=""
    if run_bounded 600 "Vosk model download" curl -fsSL --retry 3 --retry-delay 5 --connect-timeout 10 --max-time 600 "$1" -o /tmp/vosk-model.zip </dev/null; then
      ok_dl=1
    elif run_bounded 600 "Vosk model download (retry)" curl -fsSL --retry 3 --retry-delay 5 --connect-timeout 10 --max-time 600 "$1" -o /tmp/vosk-model.zip </dev/null; then
      ok_dl=1
    elif have wget && run_bounded 600 "Vosk model download (wget)" wget -q -O /tmp/vosk-model.zip "$1" </dev/null; then
      warn "Vosk model: curl route failed, wget fallback worked for $2"
      ok_dl=1
    elif run_bounded 600 "Vosk model download (http)" curl -fsSL --retry 3 --retry-delay 5 --connect-timeout 10 --max-time 600 "${1/https:/http:}" -o /tmp/vosk-model.zip </dev/null; then
      warn "Vosk model: https route failed, http fallback worked for $2"
      ok_dl=1
    fi
    if [ -n "$ok_dl" ]; then
      # Move ONLY this model's extracted dir: a broad vosk-model-* glob
      # also matches the already-installed other-language model dir,
      # which made mv fail and the en model never landed.
      if unzip -q -o /tmp/vosk-model.zip -d /root/.kiya/ \
         && [ -d "/root/.kiya/$3" ] \
         && mv "/root/.kiya/$3" "$2" 2>/dev/null; then
        ok "Vosk model ready: $2"
      else
        warn "model unpack failed: $2 (zip may be truncated — re-run: kiya voice install)"
      fi
    else
      warn "model download failed after all routes (curl/https/wget/http): $2 — re-run: kiya voice install"
    fi
    rm -f /tmp/vosk-model.zip
  }
  fetch_model "https://alphacephei.com/vosk/models/vosk-model-small-fa-0.42.zip" "/root/.kiya/vosk-model-fa" "vosk-model-small-fa-0.42"
  fetch_model "https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip" "/root/.kiya/vosk-model-en-us" "vosk-model-small-en-us-0.15"
  local fa_ok="" en_ok="" eng_ok=""
  [ -f /root/.kiya/vosk-model-fa/conf/mfcc.conf ] && fa_ok=1
  [ -f /root/.kiya/vosk-model-en-us/conf/mfcc.conf ] && en_ok=1
  if [ -x /opt/voice-venv/bin/python ] && /opt/voice-venv/bin/python -c 'import vosk' 2>/dev/null; then eng_ok=1; fi
  if [ -n "$eng_ok" ] && [ -n "$fa_ok" ] && [ -n "$en_ok" ]; then
    ok "Vosk voice engine ready (fa + en models)"
  else
    warn "Vosk incomplete: engine=$([ -n "$eng_ok" ] && echo ok || echo MISSING) fa-model=$([ -n "$fa_ok" ] && echo ok || echo MISSING) en-model=$([ -n "$en_ok" ] && echo ok || echo MISSING) — re-run: kiya voice install"
  fi
}

pack_ocr() {
  step "OCR pack (tesseract — GUI agent screen reading)"
  apt_try tesseract-ocr 2>/dev/null || apt_try tesseract || warn "tesseract install failed"
  apt_try tesseract-ocr-fas 2>/dev/null || true
  if have tesseract; then ok "tesseract ready (GUI agent can read the screen)"
  else warn "tesseract not verified — network? re-run: kiya cyber ocr"; fi
}

pack_capabilities() {
  step "Capability tools (agent downloads these on demand too)"
  apt_try ffmpeg imagemagick pandoc tesseract-ocr jq sqlite3 git curl wget unzip zip
  apt_try tesseract-ocr-fas 2>/dev/null || true
  run_bounded 600 "yt-dlp" python3 -m pip install -U --break-system-packages yt-dlp </dev/null || run_bounded 600 "yt-dlp (user)" python3 -m pip install -U yt-dlp </dev/null || warn "yt-dlp install failed/timed out (agent can retry on demand)"
  ok "Capability tools ready"
}

pack_health() {
  step "Security tools present in Ubuntu (check only — installs nothing)"
  local missing=0 t
  for t in nmap whatweb nikto sqlmap gobuster ffuf john hashid hashcat gdb radare2 \
           binwalk exiftool steghide hydra rustscan dirsearch; do
    if have "$t"; then printf '  \x1b[32m[✓]\x1b[0m %-10s %s\n' "$t" "$(command -v "$t")"
    else printf '  \x1b[2m[ ]\x1b[0m %-10s missing\n' "$t"; missing=$((missing + 1)); fi
  done
  [ "$missing" -gt 0 ] && printf '  \x1b[2m  (%s missing — install with: kiya cyber full)\x1b[0m\n' "$missing"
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
