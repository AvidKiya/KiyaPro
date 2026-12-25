# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/system.sh · Android/Termux info + weather + home banner
# ─────────────────────────────────────────────────────────────

ak_prop() {
  if ak_has getprop; then getprop "$1" 2>/dev/null | head -n 1; fi
}

ak_android_release() {
  local v; v="$(ak_prop ro.build.version.release)"
  [ -n "$v" ] && printf 'Android %s' "$v" || printf 'Android ?'
}
ak_device_model() {
  local m; m="$(ak_prop ro.product.model)"
  [ -n "$m" ] && printf '%s' "$m" || printf 'unknown'
}
ak_total_ram() {
  local kb
  kb="$(awk '/^MemTotal:/{print $2}' /proc/meminfo 2>/dev/null)"
  case "$kb" in ''|*[!0-9]*) printf '?' ;; *) printf '%d MiB' $((kb / 1024)) ;; esac
}
ak_uptime() {
  local s
  s="$(awk '{printf "%d", $1}' /proc/uptime 2>/dev/null)"
  case "$s" in ''|*[!0-9]*) printf '?' ;; *)
    printf '%dh %dm' $((s / 3600)) $(((s % 3600) / 60)) ;; esac
}
ak_device_code() {
  local m; m="$(ak_prop ro.product.device)"
  [ -n "$m" ] && printf '%s' "$m"
}
ak_build_id() {
  local m; m="$(ak_prop ro.build.id)"; [ -n "$m" ] && printf '%s' "$m" || printf 'unknown'
}
ak_baseband() {
  local m; m="$(ak_prop ro.gsm.version.baseband)"; [ -n "$m" ] && printf '%s' "$m" || printf 'unknown'
}
ak_soc_model() {
  local m
  m="$(ak_prop ro.soc.model)"; [ -n "$m" ] || m="$(ak_prop ro.board.platform)"
  [ -n "$m" ] || m="$(ak_prop ro.hardware)"; [ -n "$m" ] && printf '%s' "$m" || printf 'unknown'
}
ak_gpu_model() {
  local m
  m="$(ak_prop ro.hardware.egl)"; [ -n "$m" ] || m="$(ak_prop ro.gpu.model)"
  [ -n "$m" ] && printf '%s' "$m" || ak_soc_model
}
ak_used_ram() {
  local tot avail
  tot="$(awk '/^MemTotal:/{print $2}' /proc/meminfo 2>/dev/null)"
  avail="$(awk '/^MemAvailable:/{print $2}' /proc/meminfo 2>/dev/null)"
  case "$tot" in ''|*[!0-9]*) printf '?' ;; *)
    case "$avail" in ''|*[!0-9]*) printf '%d MiB' $((tot/1024)) ;; *)
      printf '%d MiB' $(((tot-avail)/1024)) ;; esac ;; esac
}
ak_shell_descr() {
  local sh="${SHELL##*/}"
  case "$sh" in
    fish*) printf 'fish' ;;
    *) bash --version 2>/dev/null | head -n 1 | sed 's/.*version \([0-9.]*\).*/bash \1/' ;;
  esac
}

ak_battery_pct() {
  ak_has termux-battery-status || return 0
  termux-battery-status 2>/dev/null | sed -n 's/.*"percentage"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' | head -n 1
}
ak_storage() {
  df -h "$HOME" 2>/dev/null | awk 'NR==2{print $3" used / "$2" ("$5")"}'
}

ak_system_line() {
  printf '  %s%-9s%s %s\n' "$AK_C_DIM" "$(ak_fa_display "${1:-}")" "$AK_C_RESET" "$(ak_fa_display "${2:-}")"
}

ak_system_info() {
  local bat; bat="$(ak_battery_pct)"
  ak_system_line "Android" "$(ak_android_release) · $(ak_device_model)"
  ak_system_line "Kernel"  "$(uname -r 2>/dev/null || echo '?')"
  ak_system_line "CPU"     "$(nproc 2>/dev/null || echo '?') cores · $(uname -m 2>/dev/null)"
  ak_system_line "RAM"     "$(ak_total_ram)"
  ak_system_line "Uptime"  "$(ak_uptime)"
  [ -n "$bat" ] && ak_system_line "Battery" "${bat}%"
  ak_system_line "Storage" "$(ak_storage)"
  ak_system_line "Shell"   "${SHELL:-bash}"
  ak_system_line "Ubuntu"  "$(ak_ubuntu_installed 2>/dev/null && echo 'installed ✓' || echo 'not installed')"
}

ak_weather() {
  ak_has curl || { printf '%sWeather unavailable (curl missing)%s\n' "$AK_C_DIM" "$AK_C_RESET"; return 0; }
  local out
  out="$(curl -fsS --max-time 6 --connect-timeout 3 "https://wttr.in/${AK_WTTR_LOCATION}?n" 2>/dev/null | head -n 7)" || true
  if [ -n "$out" ]; then
    printf '%s\n' "$out" | ak_colorize
  else
    printf '%sWeather unavailable (offline?)%s\n' "$AK_C_DIM" "$AK_C_RESET"
  fi
}

# Full home-screen banner used by the startup launcher.
ak_home_banner() {
  [ -t 1 ] && [ "${AK_CLEAR_SCREEN:-1}" = "1" ] && clear 2>/dev/null || true
  ak_banner "KIYA PRO" "Termux  •  Ubuntu  •  Pro Launcher v${AK_VERSION}"
  printf '\n'
  if ak_is_yes "${AK_SHOW_SYSTEM_INFO:-1}"; then
    ak_system_info
    printf '\n'
  fi
  if ak_is_yes "${AK_SHOW_WEATHER:-0}"; then
    ak_step "$(ak_t 'Weather' 'هوای منطقه') · ${AK_WTTR_LOCATION}"
    ak_weather
    printf '\n'
  fi
  printf '%s%s · %s%s\n\n' "$AK_C_DIM" "$(ak_now)" "$(date '+%A' 2>/dev/null)" "$AK_C_RESET"
}

# ── Kiya Pro update check (v4.3) ──────────────────────────────
# Checks the project repo (AK_REPO_URL) for a newer release at shell
# start, shows it, and asks before updating (AK_UPDATE_AUTO=1 = just do
# it). Throttled by AK_UPDATE_INTERVAL_H; silent when offline or when
# the repo is not published yet. Manual: `avid checkupdate`.
ak_version_newer() { # LOCAL REMOTE -> rc0 iff REMOTE is strictly newer
  local a="${1:-0.0.0}" b="${2:-}"
  [ -n "$b" ] && [ "$a" != "$b" ] || return 1
  [ "$(printf '%s\n%s\n' "$a" "$b" | sort -V | tail -n 1)" = "$b" ]
}

ak_update_stamp() { printf '%s/.update-check-stamp' "$AK_DIR"; }

ak_update_mark_checked() {
  mkdir -p "$AK_DIR" 2>/dev/null || true
  date +%s > "$(ak_update_stamp)" 2>/dev/null || true
}

ak_update_due() {
  local stamp="" last="" now="" iv=0
  stamp="$(ak_update_stamp)"
  [ -f "$stamp" ] || return 0
  last="$(cat "$stamp" 2>/dev/null)"
  case "$last" in ''|*[!0-9]*) return 0 ;; esac
  iv=$(( ${AK_UPDATE_INTERVAL_H:-24} * 3600 ))
  now="$(date +%s)"
  [ $((now - last)) -ge "$iv" ]
}

ak_remote_version() {
  local url="${AK_REPO_URL:-https://raw.githubusercontent.com/AvidKiya/KiyaPro/main}/lib/config.sh" v=""
  ak_has curl || return 1
  v="$(curl -fsSL --max-time 10 --connect-timeout 5 "$url" 2>/dev/null \
      | grep -oE 'AK_VERSION:-"?[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 \
      | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' || true)"
  [ -n "$v" ] || return 1
  printf '%s' "$v"
}

ak_update_available() { # rc0 = newer exists; sets AK_UPDATE_REMOTE_VERSION
  local remote=""
  remote="$(ak_remote_version)" || return 1
  [ -n "$remote" ] || return 1
  AK_UPDATE_REMOTE_VERSION="$remote"
  ak_version_newer "${AK_VERSION:-0.0.0}" "$remote"
}

# Applies the update: git fast-forward in a clone, or a fresh tarball
# over a zip install (the tarball never carries user config/ai.env).
ak_update_apply() {
  local target="${AK_UPDATE_REMOTE_VERSION:-جدیدترین نسخه}"
  ak_info "در حال آپدیت Kiya Pro به ${target}…"
  if [ -d "$AK_DIR/.git" ] && ak_has git; then
    git -C "$AK_DIR" pull --ff-only || { ak_err "آپدیت ناموفق بود (git pull) — تغییرات محلی را بررسی کنید"; return 1; }
    bash "$AK_DIR/install.sh" --skip-pkg || return 1
    ak_info "آپدیت انجام شد ✓ — برای دیدن نسخه جدید کافیست ترمکس را یکبار ببندید و باز کنید"
    return 0
  fi
  ak_has curl || { ak_err "curl نصب نیست: pkg install curl"; return 1; }
  local raw="${AK_REPO_URL:-https://raw.githubusercontent.com/AvidKiya/KiyaPro/main}"
  local slug="AvidKiya/KiyaPro" branch="main" url="" tmp=""
  case "$raw" in
    *githubusercontent.com/*)
      slug="${raw##*githubusercontent.com/}"; slug="${slug%/*}"
      branch="${raw##*/}"
      ;;
  esac
  url="https://github.com/$slug/archive/refs/heads/$branch.tar.gz"
  tmp="$(mktemp -d)" || return 1
  if ! curl -fsSL --max-time 180 "$url" -o "$tmp/pkg.tgz"; then
    ak_err "دانلود آپدیت ناموفق بود (اتصال اینترنت را چک کنید)"; rm -rf "$tmp"; return 1
  fi
  mkdir -p "$tmp/x"
  if ! tar -xzf "$tmp/pkg.tgz" -C "$tmp/x" --strip-components=1 || [ ! -f "$tmp/x/install.sh" ]; then
    ak_err "فایل آپدیت معتبر نیست"; rm -rf "$tmp"; return 1
  fi
  cp -a "$tmp/x/." "$AK_DIR/" || { ak_err "کپی فایل‌های جدید ناموفق بود"; rm -rf "$tmp"; return 1; }
  rm -rf "$tmp"
  bash "$AK_DIR/install.sh" --skip-pkg || return 1
  ak_info "آپدیت انجام شد ✓ — برای دیدن نسخه جدید کافیست ترمکس را یکبار ببندید و باز کنید"
  return 0
}

# Startup/manual update flow. Args: [force] [restart]
#  force=1 ignores the throttle stamp (manual `avid checkupdate`).
#  restart=1 (launcher only) re-opens the shell on the new version.
ak_update_startup_check() {
  local force="${1:-0}" restart="${2:-0}" key=""
  ak_is_yes "${AK_UPDATE_CHECK:-1}" || return 0
  if [ "$force" != "1" ]; then
    ak_update_due || return 0
  fi
  ak_update_mark_checked
  ak_update_available || return 0
  printf '\n🔄 آپدیت جدید Kiya Pro موجود است: %s → %s\n' "${AK_VERSION:-?}" "${AK_UPDATE_REMOTE_VERSION:-?}"
  if ! ak_is_yes "${AK_UPDATE_AUTO:-0}"; then
    [ -t 0 ] || return 0
    printf 'همین حالا آپدیت شود؟ [y/N] '
    IFS= read -rsn1 -t 60 key || key=""
    case "$key" in
      y|Y) printf '\n' ;;
      *) printf '\nبعداً با «avid checkupdate» می‌توانید آپدیت کنید.\n'; return 0 ;;
    esac
  fi
  if ak_update_apply; then
    if [ "$restart" = "1" ] && [ -t 0 ]; then
      printf '🔁 راه‌اندازی مجدد ترمکس با نسخه جدید…\n'
      exec env -u AK_LAUNCHER_SHOWN bash -i
    fi
  fi
  return 0
}
