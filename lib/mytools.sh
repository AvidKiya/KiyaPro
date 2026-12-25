# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/mytools.sh · «ابزار های من» (My Tools)
#
#  The Termux tools people actually reach for — programming,
#  security/pentest, network, Android and everyday utilities —
#  in one categorized menu. Tap a tool → it installs (pkg/pip,
#  with fallbacks) → it runs. No memorizing pkg names.
#
#  Registry lines: category|id|fa-name|en-name|install-specs|check-bin|run-cmd|desc
#  install-specs: ;-separated kind:pkgname (kind = pkg | pip | tur)
# ─────────────────────────────────────────────────────────────

[ -n "${AK_MYTOOLS_LOADED:-}" ] && return 0 2>/dev/null || true
AK_MYTOOLS_LOADED=1

ak_mytools_data() {
  cat <<'MYTOOLS_EOF'
dev|python|پایتون|Python 3|pkg:python|python3|python3|مفسر تعاملی پایتون
dev|nodejs|نود جی‌اس|Node.js|pkg:nodejs|node|node|ران‌تایم جاوااسکریپت + npm
dev|git|گیت|Git|pkg:git|git|git|کنترل نسخه و کار با ریپو
dev|gh|گیت‌هاب CLI|GitHub CLI|pkg:gh|gh|gh --version|مدیریت GitHub از ترمینال
dev|neovim|نئوویم|Neovim|pkg:neovim|nvim|nvim|ویرایشگر کد ترمینالی
dev|clang|کلنگ|Clang|pkg:clang|clang|clang --version|کامپایلر C و C++
dev|golang|گو لنگ|Go|pkg:golang|go|go version|زبان برنامه‌نویسی Go
dev|rust|راست|Rust|pkg:rust|cargo|cargo --version|زبان Rust (نصب سنگین)
dev|tmux|تمکس|Tmux|pkg:tmux|tmux|tmux|جلسات ماندگار و چندگانه ترمینال
dev|httpie|اچ‌تی‌تی‌پی‌ای|HTTPie|pip:httpie|http|http --version|کلاینت HTTP خوش‌دست
dev|jq|جی‌کیو|jq|pkg:jq|jq|jq --version|پردازش و فرمت‌بندی JSON
sec|nmap|اِن‌مپ|Nmap|pkg:nmap|nmap|nmap|اسکن پورت و کشف شبکه و سرویس
sec|sqlmap|اس‌کیو‌ال‌مپ|SQLMap|pkg:sqlmap;pip:sqlmap|sqlmap|sqlmap --version|تست تزریق SQL روی وب‌اپ
sec|hydra|هایدرا|Hydra|pkg:hydra|hydra|hydra|حمله دیکشنری — فقط سیستم مجاز
sec|nikto|نیکتو|Nikto|pkg:nikto|nikto|nikto|اسکنر آسیب‌پذیری وب‌سرور
sec|gobuster|گوباستر|Gobuster|pkg:gobuster|gobuster|gobuster|فازینگ مسیر، DNS و ویرهاست
sec|dirb|دیرب|Dirb|pkg:dirb|dirb|dirb|اسکنر مسیرهای وب
sec|ffuf|اِف‌اِف|ffuf|pkg:ffuf|ffuf|ffuf|فازر وب بسیار سریع
sec|john|جان|John|pkg:john|john|john|کرک آفلاین هش‌های لو رفته
sec|hashcat|هش‌کت|Hashcat|pkg:hashcat|hashcat|hashcat|بازیابی هش (بدون GPU کند است)
sec|tcpdump|تی‌سی‌پی‌دامپ|Tcpdump|pkg:tcpdump|tcpdump|tcpdump -D|مشاهده و ذخیره ترافیک شبکه
sec|masscan|مس‌اسکن|Masscan|pkg:masscan|masscan|masscan|اسکن سریع در مقیاس اینترنت
sec|wafw00f|واف‌ووف|WAFW00F|pip:wafw00f|wafw00f|wafw00f|شناسایی فایروال وب (WAF)
sec|metasploit|متاسپلویت|Metasploit|tur:metasploit|msfconsole|msfconsole|فریم‌ورک اکسپلویت (از tur-repo، سنگین)
net|curl|کرل|curl|pkg:curl|curl|curl --version|انتقال داده و تست APIها
net|wget|وگت|wget|pkg:wget|wget|wget --version|دانلود فایل از هر لینک مستقیم
net|aria2|آریا۲|Aria2|pkg:aria2|aria2c|aria2c --version|دانلودر چندنخی و تورنت
net|ytdlp|یوتیوب‌دانلودر|yt-dlp|pkg:yt-dlp;pip:yt-dlp|yt-dlp|yt-dlp --version|دانلود ویدیو و صوت از سایت‌ها
net|ffmpeg|اف‌اف‌مپگ|FFmpeg|pkg:ffmpeg|ffmpeg|ffmpeg -version|تبدیل و ویرایش صوت و ویدیو
net|openssh|اوپن‌اس‌اس‌اچ|OpenSSH|pkg:openssh|ssh|ssh|اتصال امن SSH و کپی فایل
net|openssl|اوپن‌اس‌اس‌ال|OpenSSL|pkg:openssl|openssl|openssl version|رمزنگاری، گواهی و TLS
net|iperf3|آی‌پرف۳|iPerf3|pkg:iperf3|iperf3|iperf3 --version|تست دقیق پهنای باند شبکه
net|socat|سوکت|Socat|pkg:socat|socat|socat -V|پل همه‌کاره روی سوکت‌ها و پورت‌ها
and|adb|ای‌دی‌بی|ADB + Fastboot|pkg:android-tools|adb|adb --version|ابزارهای رسمی پلتفرم اندروید
and|scrcpy|اسکرپی|Scrcpy|pkg:scrcpy|scrcpy|scrcpy|نمایش و کنترل صفحه گوشی از کامپیوتر
and|apktool|ای‌پی‌کی‌تول|Apktool|pkg:apktool|apktool|apktool|دیکامپایل و ری‌پکیج APK
and|jadx|جادکس|JADX|pkg:jadx|jadx|jadx --version|دیکامپایل DEX و JAR به جاوا
and|apkeep|ای‌پی‌کیپ|ApkKeep|pkg:apkeep|apkeep|apkeep|دانلود مستقیم APK از استورها
util|htop|اچ‌تاپ|Htop|pkg:htop|htop|htop|مانیتور تعاملی پردازش و رم
util|ranger|رنجر|Ranger|pkg:ranger|ranger|ranger|فایل‌منیجر کامل ترمینالی
util|fzf|اف‌زد‌اف|Fzf|pkg:fzf|fzf|fzf|جستجوی فازی فایل و تاریخچه دستور
util|bat|بت|Bat|pkg:bat|bat|bat --version|نمایش فایل با هایلایت سینتکس
util|eza|ای‌زا|Eza|pkg:eza|eza|eza -la|ls مدرن، رنگی و با آیکون
util|neofetch|نئوفچ|Neofetch|pkg:neofetch|neofetch|neofetch|مشخصات سیستم با لوگوی اندروید و اوبونتو
util|figlet|فیگ‌لت|Figlet|pkg:figlet|figlet|figlet "Kiya Pro"|بنرهای بزرگ ASCII
util|imagemagick|ایمیج‌ماجیک|ImageMagick|pkg:imagemagick|magick|magick --version|پردازش خط‌فرمانی تصاویر
util|nano|نانو|Nano|pkg:nano|nano|nano|ویرایشگر ساده و سریع متنی
MYTOOLS_EOF
}

ak_mytools_installed() {
  [ -n "${1:-}" ] && command -v "$1" >/dev/null 2>&1
}

ak_mytools_find() { # ID -> registry line (first match)
  printf '%s\n' "$(ak_mytools_data)" | grep -F "|${1:-}|" | head -n 1
}

# ak_mytools_install_specs SPECS BIN -> tries each spec until BIN exists.
ak_mytools_install_specs() {
  local rest="${1:-}" bin="${2:-}" spec="" kind="" name=""
  ak_has pkg || { ak_err "دستور pkg پیدا نشد — این منو داخل Termux کار می‌کند"; return 1; }
  while [ -n "$rest" ]; do
    case "$rest" in
      *';'*) spec="${rest%%;*}"; rest="${rest#*;}" ;;
      *) spec="$rest"; rest="" ;;
    esac
    kind="${spec%%:*}"; name="${spec#*:}"
    [ -n "$name" ] || continue
    case "$kind" in
      pkg)
        ak_info "در حال نصب با pkg: $name …"
        pkg install -y "$name" >/dev/null 2>&1 || pkg install -y "$name"
        ;;
      pip)
        ak_info "در حال نصب با pip: $name …"
        python3 -m pip install -U "$name" >/dev/null 2>&1 || python3 -m pip install -U "$name"
        ;;
      tur)
        ak_info "افزودن tur-repo و نصب $name (کمی طول می‌کشد)…"
        pkg install -y tur-repo >/dev/null 2>&1 || true
        pkg install -y "$name" >/dev/null 2>&1 || pkg install -y "$name"
        ;;
      *) continue ;;
    esac
    ak_mytools_installed "$bin" && return 0
  done
  return 1
}

# ak_mytools_install_only ID -> installs if missing; rc0 when ready.
ak_mytools_install_only() {
  local id="${1:-}" line="" _c0="" _i0="" fa="" en="" specs="" bin="" run="" desc=""
  line="$(ak_mytools_find "$id")"
  [ -n "$line" ] || return 1
  IFS='|' read -r _c0 _i0 fa en specs bin run desc <<< "$line"
  [ -n "$run" ] || return 1
  if ak_mytools_installed "$bin"; then
    ak_info "✓ $fa ($en) از قبل نصب است"
    return 0
  fi
  ak_mytools_install_specs "$specs" "$bin"
}

# ak_mytools_open ID -> install (if needed) then RUN the tool.
ak_mytools_open() {
  local id="${1:-}" line="" _c0="" _i0="" fa="" en="" specs="" bin="" run="" desc=""
  line="$(ak_mytools_find "$id")"
  [ -n "$line" ] || return 1
  IFS='|' read -r _c0 _i0 fa en specs bin run desc <<< "$line"
  if declare -F ak_audit_log >/dev/null 2>&1; then ak_audit_log "mytools" "open" "$id"; fi
  ak_banner "$fa · $en" "$desc"
  if ! ak_mytools_install_only "$id"; then
    ak_err "نصب «$fa» انجام نشد — اتصال اینترنت را بررسی کنید"
    ak_pause
    return 1
  fi
  printf '\n▶ در حال اجرا: %s\n\n' "$run"
  bash -c "$run" || true
  printf '\n'
  ak_pause
}

ak_mytools_cat_title() {
  case "${1:-}" in
    dev) printf '💻 برنامه‌نویسی و توسعه' ;;
    sec) printf '☣️ امنیت و تست نفوذ (فقط سیستم‌های مجاز)' ;;
    net) printf '🌐 شبکه و دانلود' ;;
    and) printf '📱 ابزارهای اندروید' ;;
    util) printf '🧩 ابزارهای کاربردی ترمکس' ;;
    *) printf '🧰 ابزار های من' ;;
  esac
}

ak_mytools_category_menu() {
  local cat="${1:-}" title="${2:-}" c="" id="" fa="" en="" specs="" bin="" run="" desc="" mark=""
  local -a ids=() labels=()
  while IFS='|' read -r c id fa en specs bin run desc; do
    [ "$c" = "$cat" ] || continue
    [ -n "$specs" ] && [ -n "$run" ] || continue
    [ -n "$desc" ] || desc="—"
    ids+=("$id")
    if ak_mytools_installed "$bin"; then mark="✓"; else mark="⬇"; fi
    labels+=("$mark  $fa · $en")
  done <<< "$(ak_mytools_data)"
  [ "${#ids[@]}" -gt 0 ] || { ak_err "ابزاری در این دسته پیدا نشد"; return 1; }
  while true; do
    clear 2>/dev/null || true
    ak_banner "$title" "✓ نصب‌شده · ⬇ با انتخاب، نصب و اجرا می‌شود"
    ak_select "" "⬇️  نصب همه ابزارهای این دسته" "${labels[@]}" "← بازگشت" || return 0
    if [ "$AK_SELECTED_INDEX" -ge $(( ${#ids[@]} + 1 )) ]; then
      return 0
    elif [ "$AK_SELECTED_INDEX" = "0" ]; then
      local tid=""
      for tid in "${ids[@]}"; do
        ak_mytools_install_only "$tid" || ak_warn "نصب $tid ناموفق بود — رد می‌شویم"
      done
      ak_info "نصب دسته تمام شد ✓"
      ak_pause
    else
      ak_mytools_open "${ids[$((AK_SELECTED_INDEX - 1))]}"
    fi
  done
}

# «ابزار های من» — main My Tools menu (hub + `kiya mytools`).
ak_menu_mytools() {
  while true; do
    clear 2>/dev/null || true
    ak_banner "ابزار های من · MY TOOLS" "هر ابزار معروف ترمکس — بزن، نصب و اجرا می‌شود"
    ak_select "" \
      "💻  برنامه‌نویسی و توسعه" \
      "☣️  امنیت و تست نفوذ" \
      "🌐  شبکه و دانلود" \
      "📱  ابزارهای اندروید" \
      "🧩  ابزارهای کاربردی ترمکس" \
      "🤖  ابزارهای هوش مصنوعی (۸ CLI)" \
      "🕹️  جعبه ابزار اوبونتو (پیشرفته)" \
      "← بازگشت" || return 0
    case "$AK_SELECTED_INDEX" in
      0) ak_mytools_category_menu dev "$(ak_mytools_cat_title dev)" ;;
      1) ak_mytools_category_menu sec "$(ak_mytools_cat_title sec)" ;;
      2) ak_mytools_category_menu net "$(ak_mytools_cat_title net)" ;;
      3) ak_mytools_category_menu and "$(ak_mytools_cat_title and)" ;;
      4) ak_mytools_category_menu util "$(ak_mytools_cat_title util)" ;;
      5) declare -F ak_menu_ai >/dev/null 2>&1 && ak_menu_ai ;;
      6) declare -F ak_menu_toolkit >/dev/null 2>&1 && ak_menu_toolkit ;;
      7) return 0 ;;
    esac
  done
}
