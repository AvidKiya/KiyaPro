#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro — Launcher PRO · test suite
#  Run anywhere (Linux/macOS/Termux):   bash tests/run_tests.sh
#  Uses a throwaway HOME + mock `pkg`/`proot-distro` — touches
#  nothing on the host system.
# ─────────────────────────────────────────────────────────────
set -u

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0; FAIL=0; FAILED_NAMES=""

t_pass() { PASS=$((PASS + 1)); printf '\033[32m[PASS]\033[0m %s\n' "$1"; }
t_fail() { FAIL=$((FAIL + 1)); FAILED_NAMES="$FAILED_NAMES $1"; printf '\033[31m[FAIL]\033[0m %s\n' "$1"; }
check() { # check NAME RESULT(0/1)
  if [ "$2" = "0" ]; then t_pass "$1"; else t_fail "$1"; fi
}

TMP_ROOT="$(mktemp -d)"
TEST_HOME="$TMP_ROOT/home"
TEST_PREFIX="$TEST_HOME/usr"
MOCK_BIN="$TMP_ROOT/mock-bin"
mkdir -p "$TEST_HOME" "$MOCK_BIN" \
  "$TEST_PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/bin" \
  "$TEST_PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/usr"
touch "$TEST_PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/bin/bash"
mkdir -p "$TEST_PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/root/.opencode/bin" \
         "$TEST_PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/root/.mimocode/bin"
touch "$TEST_PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/root/.opencode/bin/opencode" \
      "$TEST_PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/root/.mimocode/bin/mimo"
chmod +x "$TEST_PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/root/.opencode/bin/opencode" \
         "$TEST_PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu/root/.mimocode/bin/mimo"

cleanup() { [ "${TEST_KEEP:-0}" = "1" ] || rm -rf "$TMP_ROOT"; }
trap cleanup EXIT

# ── mocks ────────────────────────────────────────────────────
printf '#!/bin/sh\necho "mock pkg $*" >> "%s/mock.log"\nexit 0\n' "$TMP_ROOT" > "$MOCK_BIN/pkg"
cat > "$MOCK_BIN/proot-distro" <<EOF
#!/bin/sh
echo "mock proot-distro \$*" >> "$TMP_ROOT/mock.log"
case "\$*" in *prompt-api*|*phone-prompt*) echo mock-ai-reply ;; esac
exit 0
EOF
printf '#!/bin/sh\necho mock-device\n' > "$MOCK_BIN/getprop"
printf '#!/bin/sh\necho "toast:$@"\n' > "$MOCK_BIN/termux-toast"
printf '#!/bin/sh\nwhile [ $# -gt 0 ]; do if [ "$1" = "-f" ]; then shift; echo audio > "$1"; fi; shift; done\n' > "$MOCK_BIN/termux-microphone-record"
printf '#!/bin/sh\necho "tts:$@"\n' > "$MOCK_BIN/termux-tts-speak"
printf '#!/bin/sh\necho بله\n' > "$MOCK_BIN/termux-speech-to-text"
printf '#!/bin/sh\necho "rish:$@"\n' > "$MOCK_BIN/rish"
chmod +x "$MOCK_BIN/"*
export PATH="$MOCK_BIN:$PATH"
export HOME="$TEST_HOME"
export PREFIX="$TEST_PREFIX"

printf '\n== Syntax ==\n'
SYNTAX_OK=0
for f in "$PROJECT_DIR"/install.sh "$PROJECT_DIR"/uninstall.sh "$PROJECT_DIR"/update.sh \
         "$PROJECT_DIR"/bin/kiya "$PROJECT_DIR"/lib/*.sh "$PROJECT_DIR"/scripts/*.sh; do
  bash -n "$f" 2>/dev/null || { SYNTAX_OK=1; printf '  syntax error: %s\n' "$f"; }
done
check "bash -n (all shell scripts)" "$SYNTAX_OK"

printf '\n== Static analysis ==\n'
if command -v shellcheck >/dev/null 2>&1; then
  shellcheck -S warning -x \
    "$PROJECT_DIR/install.sh" "$PROJECT_DIR/uninstall.sh" "$PROJECT_DIR/update.sh" \
    "$PROJECT_DIR/bin/kiya" "$PROJECT_DIR/lib/"*.sh "$PROJECT_DIR/scripts/"*.sh \
    "$PROJECT_DIR/tests/run_tests.sh" >/dev/null 2>&1
  check "shellcheck -S warning" "$?"
else
  printf '  [skip] shellcheck not installed\n'
fi

printf '\n== Python ==\n'
if command -v python3 >/dev/null 2>&1; then
  python3 -m py_compile "$PROJECT_DIR/web/app.py" 2>/dev/null
  check "python3 -m py_compile web/app.py" "$?"
  python3 -m py_compile "$PROJECT_DIR/web/provider.py" "$PROJECT_DIR/scripts/stt_transcribe.py" 2>/dev/null
  check "python3 -m py_compile provider + stt_transcribe" "$?"
else
  printf '  [skip] python3 not found\n'
fi

printf '\n== Install (mocked Termux, throwaway HOME) ==\n'
bash "$PROJECT_DIR/install.sh" --skip-pkg --yes --no-fish >"$TMP_ROOT/install1.log" 2>&1
check "install.sh --skip-pkg" "$?"
if [ -x "$TEST_HOME/.termux-kiya/bin/kiya" ]; then
  t_pass "bin/kiya installed + executable"
else
  t_fail "bin/kiya installed + executable"
fi
[ -f "$TEST_HOME/.bashrc" ] && grep -Fxq '# >>> KIYA_LAUNCHER >>>' "$TEST_HOME/.bashrc"
check "bashrc has launcher block" "$?"
if [ -L "$TEST_PREFIX/bin/kiya" ]; then
  t_pass "kiya symlink in PREFIX/bin"
else
  t_fail "kiya symlink in PREFIX/bin"
fi

# Idempotency + config preservation
printf '\n# my custom setting\nAK_NAME="Tester"\n' >> "$TEST_HOME/.termux-kiya/config"
printf '# user bashrc line\n' >> "$TEST_HOME/.bashrc"
bash "$PROJECT_DIR/install.sh" --skip-pkg --yes --no-fish >"$TMP_ROOT/install2.log" 2>&1
check "re-install (idempotent)" "$?"
COUNT="$(grep -c '^# >>> KIYA_LAUNCHER >>>$' "$TEST_HOME/.bashrc")"
if [ "$COUNT" = "1" ]; then
  t_pass "launcher block appears exactly once (got $COUNT)"
else
  t_fail "launcher block appears exactly once (got $COUNT)"
fi
grep -q 'AK_NAME="Tester"' "$TEST_HOME/.termux-kiya/config"
check "existing config preserved on re-install" "$?"
grep -q '# user bashrc line' "$TEST_HOME/.bashrc"
check "existing ~/.bashrc content preserved" "$?"

printf '\n== Dry run ==\n'
bash "$PROJECT_DIR/install.sh" --dry-run --skip-pkg >"$TMP_ROOT/dry.log" 2>&1
check "install.sh --dry-run" "$?"
grep -q '\[dry-run\]' "$TMP_ROOT/dry.log"; check "dry-run prints planned actions" "$?"

printf '\n== Launcher behaviour ==\n'
OUT="$(printf '' | timeout 10 bash -c '. "$HOME/.termux-kiya/scripts/launcher.sh"; echo SOURCED_OK' 2>&1)"
case "$OUT" in *SOURCED_OK*) check "non-interactive source returns silently" 0 ;; *) check "non-interactive source returns silently" 1 ;; esac

OUT="$(printf 'q\n' | timeout 15 env HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" PATH="$PATH" bash -i 2>&1 || true)"
case "$OUT" in
  *"Choose your environment"*|*"محیط موردنظر"*|*"Normal Termux"*) check "startup shows classic menu (Kiya inside), q exits" 0 ;;
  *) check "startup shows classic menu (Kiya inside), q exits" 1; printf '%s\n' "$OUT" | head -20 ;;
esac
OUT="$(printf '6\necho CLASSIC_OK_$((6*7))\n' | timeout 15 env HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" PATH="$PATH" bash -i 2>&1 || true)"
case "$OUT" in
  *CLASSIC_OK_42*) check "classic menu option 6 exits to plain bash" 0 ;;
  *) check "classic menu option 6 exits to plain bash" 1; printf '%s\n' "$OUT" | head -20 ;;
esac
OUT="$(printf '5\nq\n' | timeout 20 env HOME="$TEST_HOME" PREFIX="$TEST_PREFIX" PATH="$PATH" bash -i 2>&1 || true)"
case "$OUT" in
  *"MY TOOLS"*) check "startup menu item 5 opens My Tools" 0 ;;
  *) check "startup menu item 5 opens My Tools" 1; printf '%s\n' "$OUT" | head -20 ;;
esac

printf '\n== kiya commands ==\n'
"$TEST_HOME/.termux-kiya/bin/kiya" version >/dev/null 2>&1
check "kiya version" "$?"
"$TEST_HOME/.termux-kiya/bin/kiya" ubuntu info >/dev/null 2>&1
check "kiya ubuntu info (mock rootfs)" "$?"
OUT="$("$TEST_HOME/.termux-kiya/bin/kiya" health 2>&1)"
case "$OUT" in *"Health Check"*) check "kiya health runs doctor" 0 ;; *) check "kiya health runs doctor" 1 ;; esac

printf '\n== Logos, splash & AI status ==\n'
OUT="$("$TEST_HOME/.termux-kiya/bin/kiya" logos 2>&1)"
case "$OUT" in *TERMUX*UBUNTU*) check "kiya logos shows Termux + Ubuntu" 0 ;; *) check "kiya logos shows Termux + Ubuntu" 1 ;; esac
case "$OUT" in *"█"*) check "logos render block artwork" 0 ;; *) check "logos render block artwork" 1 ;; esac
OUT="$("$TEST_HOME/.termux-kiya/bin/kiya" splash termux 2>&1)"
case "$OUT" in *"OS: Android"*RAM:*) check "termux splash: logo + system specs" 0 ;; *) check "termux splash: logo + system specs" 1 ;; esac
OUT="$("$TEST_HOME/.termux-kiya/bin/kiya" ai status 2>&1)"
case "$OUT" in *opencode*installed*) check "kiya ai status detects AI CLI (mock rootfs)" 0 ;; *) check "kiya ai status detects AI CLI (mock rootfs)" 1; printf '%s\n' "$OUT" | head -10 ;; esac

printf '\n== Ubuntu splash, provider API & phone agent ==\n'
if [ -f "$TEST_HOME/.termux-kiya/ai.env" ]; then
  t_pass "ai.env created by installer"
else
  t_fail "ai.env created by installer"
fi
OUT="$("$TEST_HOME/.termux-kiya/bin/kiya" splash ubuntu 2>&1)"
case "$OUT" in *OS:*"AI CLI:"*) check "ubuntu splash: logo + specs + AI count" 0 ;; *) check "ubuntu splash: logo + specs + AI count" 1 ;; esac

if command -v python3 >/dev/null 2>&1; then
  AK_DIR="$TEST_HOME/.termux-kiya" AK_API_HOST=127.0.0.1 AK_API_PORT=18766 \
    AK_UBUNTU_DISTRO=ubuntu PREFIX="$TEST_PREFIX" \
    timeout 20 python3 "$PROJECT_DIR/web/provider.py" >"$TMP_ROOT/provider.log" 2>&1 &
  API_PID=$!
  sleep 2
  if command -v curl >/dev/null 2>&1; then
    MODELS="$(curl -fsS --max-time 5 http://127.0.0.1:18766/v1/models 2>/dev/null || true)"
    CHAT="$(curl -fsS --max-time 10 -H 'Content-Type: application/json' \
      -d '{"model":"opencode","messages":[{"role":"user","content":"hello"}]}' \
      http://127.0.0.1:18766/v1/chat/completions 2>/dev/null || true)"
  else
    MODELS=""; CHAT=""
  fi
  kill "$API_PID" 2>/dev/null || true; wait "$API_PID" 2>/dev/null || true
  case "$MODELS" in *opencode*) check "provider /v1/models lists installed CLIs" 0 ;; *) check "provider /v1/models lists installed CLIs" 1 ;; esac
  case "$CHAT" in *mock-ai-reply*) check "provider chat completions via CLI" 0 ;; *) check "provider chat completions via CLI" 1; printf '%s\n' "$CHAT" | head -5 ;; esac
else
  printf '  [skip] python3 not found (provider tests)\n'
fi

cat > "$TMP_ROOT/phone-test.sh" <<'PHONE_EOF'
. "$AK_DIR/lib/utils.sh"
. "$AK_DIR/lib/config.sh"
. "$AK_DIR/lib/ui.sh"
. "$AK_DIR/lib/system.sh"
. "$AK_DIR/lib/phone.sh"
ak_phone_execute_json '{"action":"toast","message":"hello-phone"}'
PHONE_EOF
OUT="$(AK_DIR="$TEST_HOME/.termux-kiya" HOME="$TEST_HOME" PATH="$PATH" bash "$TMP_ROOT/phone-test.sh" 2>&1)"
case "$OUT" in *hello-phone*) check "phone agent JSON dispatch (toast)" 0 ;; *) check "phone agent JSON dispatch (toast)" 1; printf '%s\n' "$OUT" | head -5 ;; esac

printf '\n== Voice (mocked mic/TTS) ==\n'
cat > "$TMP_ROOT/voice-test.sh" <<'VOICE_EOF'
. "$AK_DIR/lib/utils.sh"
. "$AK_DIR/lib/config.sh"
. "$AK_DIR/lib/ui.sh"
. "$AK_DIR/lib/system.sh"
. "$AK_DIR/lib/voice.sh"
ak_voice_record 1 "$HOME/voice-test.wav" && [ -s "$HOME/voice-test.wav" ] && echo RECORDED
ak_voice_speak "hello-voice-test"
VOICE_EOF
OUT="$(AK_DIR="$TEST_HOME/.termux-kiya" HOME="$TEST_HOME" PATH="$PATH" bash "$TMP_ROOT/voice-test.sh" 2>&1)"
case "$OUT" in *RECORDED*hello-voice-test*) check "voice record + speak (mocked Termux:API)" 0 ;; *) check "voice record + speak (mocked Termux:API)" 1; printf '%s\n' "$OUT" | head -8 ;; esac

printf '\n== Complete agent v4 (audit/readonly/voice-confirm/shizuku) ==\n'
cat > "$TMP_ROOT/complete-test.sh" <<'COMP_EOF'
. "$AK_DIR/lib/utils.sh"
. "$AK_DIR/lib/config.sh"
. "$AK_DIR/lib/ui.sh"
. "$AK_DIR/lib/system.sh"
. "$AK_DIR/lib/audit.sh"
. "$AK_DIR/lib/phone.sh"
. "$AK_DIR/lib/voice.sh"
. "$AK_DIR/lib/shizuku.sh"
. "$AK_DIR/lib/ai_catalog.sh"
. "$AK_DIR/lib/capabilities.sh"
. "$AK_DIR/lib/mytools.sh"
AK_PHONE_READONLY=1
ak_phone_execute_json '{"action":"notify","title":"t","message":"m"}' 2>/dev/null || echo READONLY_BLOCKED
AK_PHONE_READONLY=0
ak_phone_execute_json '{"action":"toast","message":"audit-me"}' >/dev/null 2>&1
grep -q "toast" "$AK_DIR/audit.log" 2>/dev/null && echo AUDIT_OK
ak_phone_is_never_voice sms_send && echo NEVER_OK
ak_voice_confirm_yesno "toast" >/dev/null 2>&1 && echo VOICE_YES_OK
ak_shizuku_exec "input tap 10 20" noconfirm 2>/dev/null | grep -q "rish:" && echo RISH_OK
ak_shizuku_exec "rm -rf /" noconfirm 2>/dev/null || echo RISH_DENIED
ak_automation_install >/dev/null 2>&1 && [ -x "$HOME/.termux/boot/kiya-boot" ] && echo AUTO_OK
case "$(ak_ai_cost_label opencode)" in *FREE*) echo COST_OK ;; esac
ak_capability_install_cmd yt-dlp | grep -q "pip" && echo CAP_OK
ak_audit_log "sec-test" "ok" "$(printf 'line1\nFORGED-LINE')"
grep -q "FORGED-LINE" "$AK_DIR/audit.log" 2>/dev/null && ! grep -q "^FORGED-LINE" "$AK_DIR/audit.log" && echo AUDIT_SAN_OK
ak_kiya_wake_extract "Kiya بگو سلام به دنیا" | grep -q "سلام" && ! ak_kiya_wake_extract "hello there" >/dev/null 2>&1 && echo WAKE_OK
ak_version_newer 4.2.1 4.3.0 && ! ak_version_newer 4.3.0 4.2.1 && ! ak_version_newer 4.3.0 4.3.0 && echo VER_OK
[ "$(ak_mytools_data | grep -cE '^(dev|sec|net|and|util)\|')" -ge 40 ] && echo MYTOOLS_OK
_fa_out="$(printf 'ابزار من' | python3 "$AK_DIR/scripts/fa_reshape.py" 2>/dev/null)"
[ -n "$_fa_out" ] && [ "$_fa_out" != "ابزار من" ] && ! printf '%s' "$_fa_out" | grep -q 'ا' && echo FA_OK
printf 'نسخه Kiya Pro جدید' | python3 "$AK_DIR/scripts/fa_reshape.py" 2>/dev/null | grep -q "Kiya Pro" && echo FA2_OK
COMP_EOF
OUT="$(AK_DIR="$TEST_HOME/.termux-kiya" HOME="$TEST_HOME" PATH="$PATH" bash "$TMP_ROOT/complete-test.sh" 2>&1)"
case "$OUT" in *READONLY_BLOCKED*) check "readonly mode blocks agent actions" 0 ;; *) check "readonly mode blocks agent actions" 1; printf '%s\n' "$OUT" | head -8 ;; esac
case "$OUT" in *AUDIT_OK*) check "audit log records actions" 0 ;; *) check "audit log records actions" 1; printf '%s\n' "$OUT" | head -8 ;; esac
case "$OUT" in *NEVER_OK*) check "never-voice list (sms_send)" 0 ;; *) check "never-voice list (sms_send)" 1 ;; esac
case "$OUT" in *VOICE_YES_OK*) check "voice confirmation yes (mock STT)" 0 ;; *) check "voice confirmation yes (mock STT)" 1; printf '%s\n' "$OUT" | head -8 ;; esac
case "$OUT" in *RISH_OK*) check "shizuku exec allowlisted (mock rish)" 0 ;; *) check "shizuku exec allowlisted (mock rish)" 1; printf '%s\n' "$OUT" | head -8 ;; esac
case "$OUT" in *RISH_DENIED*) check "shizuku exec denies dangerous cmd" 0 ;; *) check "shizuku exec denies dangerous cmd" 1 ;; esac
case "$OUT" in *AUTO_OK*) check "automation boot hook installed" 0 ;; *) check "automation boot hook installed" 1; printf '%s\n' "$OUT" | head -8 ;; esac
case "$OUT" in *COST_OK*) check "ai catalog: opencode badged FREE" 0 ;; *) check "ai catalog: opencode badged FREE" 1 ;; esac
case "$OUT" in *CAP_OK*) check "capability registry (yt-dlp -> pip)" 0 ;; *) check "capability registry (yt-dlp -> pip)" 1 ;; esac
case "$OUT" in *AUDIT_SAN_OK*) check "audit sanitizes newlines (no forged lines)" 0 ;; *) check "audit sanitizes newlines" 1 ;; esac
case "$OUT" in *WAKE_OK*) check "wake extract: Kiya + task, rejects no-wake" 0 ;; *) check "wake extract" 1 ;; esac
case "$OUT" in *VER_OK*) check "update version compare (sort -V)" 0 ;; *) check "update version compare" 1 ;; esac
case "$OUT" in *MYTOOLS_OK*) check "mytools registry >= 40 tools" 0 ;; *) check "mytools registry" 1 ;; esac
case "$OUT" in *FA_OK*) check "Persian reshaping to presentation forms" 0 ;; *) check "Persian reshaping" 1 ;; esac
case "$OUT" in *FA2_OK*) check "reshaping keeps Latin runs intact" 0 ;; *) check "reshaping mixed line" 1 ;; esac
INTENT_EN="$(printf 'toast hello-local' | python3 "$PROJECT_DIR/scripts/intent_local.py" 2>/dev/null)"
case "$INTENT_EN" in *'"action": "toast"'*) check "local intent parser EN (toast)" 0 ;; *) check "local intent parser EN (toast)" 1 ;; esac
INTENT_FA="$(printf 'باتری' | python3 "$PROJECT_DIR/scripts/intent_local.py" 2>/dev/null)"
case "$INTENT_FA" in *'"action": "battery"'*) check "local intent parser FA (battery)" 0 ;; *) check "local intent parser FA (battery)" 1 ;; esac
INTENT_TASK="$(printf 'دانلود ویدیو از یوتیوب' | python3 "$PROJECT_DIR/scripts/intent_local.py" 2>/dev/null)"
case "$INTENT_TASK" in *'"action": "ubuntu_task"'*) check "local intent -> ubuntu_task (download)" 0 ;; *) check "local intent -> ubuntu_task (download)" 1 ;; esac
[ -f "$PROJECT_DIR/install-remote.sh" ] && bash -n "$PROJECT_DIR/install-remote.sh" 2>/dev/null && grep -q "AvidKiya/KiyaPro" "$PROJECT_DIR/install-remote.sh"
check "remote one-command installer (syntax+repo)" "$?"
grep -q "run_bounded() {" "$PROJECT_DIR/scripts/ubuntu-patch.sh" && grep -q "run_bounded 600" "$PROJECT_DIR/scripts/ubuntu-patch.sh" && grep -q "run_bounded() {" "$PROJECT_DIR/scripts/ubuntu-packs.sh" && grep -q "run_bounded 600" "$PROJECT_DIR/scripts/ubuntu-packs.sh" && grep -q "run_bounded() {" "$PROJECT_DIR/install.sh" && grep -q "timeout 120 fish" "$PROJECT_DIR/bin/kiya" && grep -q "batman theme active" "$PROJECT_DIR/install.sh" && grep -q "batman theme active" "$PROJECT_DIR/scripts/ubuntu-patch.sh" && grep -q "apt_try nodejs npm" "$PROJECT_DIR/scripts/ubuntu-patch.sh" && grep -q "npmmirror" "$PROJECT_DIR/scripts/ubuntu-patch.sh" && grep -q "mirrors.aliyun.com" "$PROJECT_DIR/scripts/ubuntu-packs.sh" && grep -q "vosk-model-en-us/conf" "$PROJECT_DIR/scripts/ubuntu-packs.sh" && grep -q "kiya cyber full" "$PROJECT_DIR/scripts/ubuntu-packs.sh" && test -x "$PROJECT_DIR/bin/kiya" && grep -q "AK_STARTUP_HUB" "$PROJECT_DIR/scripts/launcher.sh" && grep -q "_same_path" "$PROJECT_DIR/install.sh"
check "network installs use run_bounded heartbeat (no silent hangs)" "$?"
OUT="$("$TEST_HOME/.termux-kiya/bin/kiya" ai free 2>&1)"
case "$OUT" in *FREE*) check "kiya ai free catalog" 0 ;; *) check "kiya ai free catalog" 1; printf '%s\n' "$OUT" | head -5 ;; esac
OUT="$("$TEST_HOME/.termux-kiya/bin/kiya" help 2>&1)"
case "$OUT" in *setup*agent*) check "kiya help lists setup+agent" 0 ;; *) check "kiya help lists setup+agent" 1 ;; esac
case "$OUT" in *"Kiya Pro"*) check "branding: Kiya Pro in help" 0 ;; *) check "branding: Kiya Pro in help" 1 ;; esac
bash "$PROJECT_DIR/install.sh" --full --dry-run --skip-pkg >/dev/null 2>&1
check "install.sh --full --dry-run" "$?"
OUT="$(printf 'q\n' | "$TEST_HOME/.termux-kiya/bin/kiya" assistant 2>&1)"
case "$OUT" in *"KIYA PRO"*) check "kiya assistant home (pipe mode, q exits)" 0 ;; *) check "kiya assistant home" 1; printf '%s\n' "$OUT" | head -5 ;; esac
OUT="$(printf 'باتری\nq\n' | "$TEST_HOME/.termux-kiya/bin/kiya" assistant 2>&1)"
case "$OUT" in *battery*|*باتری*) check "Kiya typed task routes (battery)" 0 ;; *) check "Kiya typed task routes" 1; printf '%s\n' "$OUT" | head -8 ;; esac
OUT="$(printf 'q\n' | timeout 20 "$TEST_HOME/.termux-kiya/bin/kiya" mytools 2>&1)"
case "$OUT" in *"MY TOOLS"*) check "kiya mytools menu opens" 0 ;; *) check "kiya mytools menu opens" 1; printf '%s\n' "$OUT" | head -8 ;; esac
OUT="$(timeout 5 env AK_API_HOST=0.0.0.0 AK_API_TOKEN= python3 "$PROJECT_DIR/web/provider.py" 2>&1)"; _rc=$?
case "$OUT" in *AK_API_TOKEN*) [ "$_rc" != "0" ] && check "provider refuses public bind without token" 0 || check "provider refuses public bind without token" 1 ;; *) check "provider refuses public bind without token" 1 ;; esac
KIYA_SRC=/ bash "$PROJECT_DIR/install-remote.sh" >/dev/null 2>&1; _rc=$?
case "$_rc" in 0) check "install-remote refuses unsafe KIYA_SRC=/" 1 ;; *) check "install-remote refuses unsafe KIYA_SRC=/" 0 ;; esac


printf '\n== proot-distro rootfs layouts ==\n'
# proot-distro >= 5: containers/<name>/rootfs (preferred);
# older releases: installed-rootfs/<name>. Both must resolve.
PD5="$TMP_ROOT/pd5"
mkdir -p "$PD5/var/lib/proot-distro/containers/ubuntu/rootfs/usr" \
         "$PD5/var/lib/proot-distro/installed-rootfs/ubuntu/usr"
PD_OUT="$(AK_PREFIX="$PD5" AK_DIR="$TEST_HOME/.termux-kiya" bash -c '. "$AK_DIR/lib/ubuntu.sh"; ak_ubuntu_rootfs' 2>/dev/null)"
case "$PD_OUT" in *"/containers/ubuntu/rootfs") check "proot-distro v5 layout preferred (containers/<name>/rootfs)" 0 ;; *) check "proot-distro v5 layout preferred (containers/<name>/rootfs)" 1; printf '  got: %s\n' "$PD_OUT" ;; esac
rm -rf "$PD5/var/lib/proot-distro/containers"
PD_OUT="$(AK_PREFIX="$PD5" AK_DIR="$TEST_HOME/.termux-kiya" bash -c '. "$AK_DIR/lib/ubuntu.sh"; ak_ubuntu_rootfs' 2>/dev/null)"
case "$PD_OUT" in *"/installed-rootfs/ubuntu") check "legacy rootfs layout fallback (installed-rootfs/<name>)" 0 ;; *) check "legacy rootfs layout fallback (installed-rootfs/<name>)" 1; printf '  got: %s\n' "$PD_OUT" ;; esac
[ "$(AK_PREFIX="$PD5" AK_DIR="$TEST_HOME/.termux-kiya" bash -c '. "$AK_DIR/lib/ubuntu.sh"; ak_ubuntu_installed && echo yes' 2>/dev/null)" = "yes" ]
check "ak_ubuntu_installed true on legacy layout" "$?"

printf '\n== Web dashboard ==\n'
if command -v python3 >/dev/null 2>&1; then
  AK_DIR="$TEST_HOME/.termux-kiya" AK_WEB_PORT=18765 PREFIX="$TEST_PREFIX" \
    timeout 15 python3 "$PROJECT_DIR/web/app.py" >"$TMP_ROOT/web.log" 2>&1 &
  WEB_PID=$!
  sleep 2
  if command -v curl >/dev/null 2>&1; then
    HEALTH="$(curl -fsS --max-time 5 http://127.0.0.1:18765/healthz 2>/dev/null || true)"
    API="$(curl -fsS --max-time 5 http://127.0.0.1:18765/api/status 2>/dev/null || true)"
  else
    HEALTH="$(python3 -c 'import urllib.request;print(urllib.request.urlopen("http://127.0.0.1:18765/healthz",timeout=5).read().decode())' 2>/dev/null || true)"
    API="$(python3 -c 'import urllib.request;print(urllib.request.urlopen("http://127.0.0.1:18765/api/status",timeout=5).read().decode())' 2>/dev/null || true)"
  fi
  kill "$WEB_PID" 2>/dev/null || true; wait "$WEB_PID" 2>/dev/null || true
  [ "$HEALTH" = "ok" ]; check "web /healthz" "$?"
  case "$API" in *'"ubuntu_installed": true'*) check "web /api/status detects Ubuntu" 0 ;; *) check "web /api/status detects Ubuntu" 1 ;; esac
else
  printf '  [skip] python3 not found\n'
fi

printf '\n== Uninstall ==\n'
bash "$PROJECT_DIR/uninstall.sh" --yes >"$TMP_ROOT/uninstall.log" 2>&1
check "uninstall.sh --yes" "$?"
if grep -Fxq '# >>> KIYA_LAUNCHER >>>' "$TEST_HOME/.bashrc" 2>/dev/null; then
  check "uninstall removes bashrc block" 1
else
  check "uninstall removes bashrc block" 0
fi
[ ! -e "$TEST_HOME/.termux-kiya" ]
check "uninstall --yes removes app dir" "$?"
[ ! -L "$TEST_PREFIX/bin/kiya" ]
check "uninstall removes kiya symlink" "$?"

printf '\n========================================\n'
printf 'Tests: %d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -gt 0 ] && printf 'Failed:%s\n' "$FAILED_NAMES"
printf '========================================\n'
[ "$FAIL" -eq 0 ]
