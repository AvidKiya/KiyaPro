# Kiya Pro 🚀

![version](https://img.shields.io/badge/version-4.4.2-7c3aed) ![license](https://img.shields.io/badge/license-MIT-06b6d4) ![platform](https://img.shields.io/badge/Termux%20%7C%20Android-environment) ![shell](https://img.shields.io/badge/bash-5.x-lightgrey) ![tests](https://img.shields.io/badge/tests-67%20passing-brightgreen)

**فارسی:** لانچر استارتاپ حرفه‌ای برای Termux — موقع باز شدن هر سشن، بین **Termux**، **اوبونتو واقعی (proot-distro)**، نصب‌کننده‌ی اوبونتو و هاب مدیریتی کامل انتخاب می‌کنید. نسخه‌ی بازنویسی‌شده و ماژولار پروژه‌ی [AvidKiya/Termux-Ubuntu-Launcher](https://github.com/AvidKiya/Termux-Ubuntu-Launcher) با رابط کاربری تمیز، منوی جهت‌دار (↑↓)، نصب امن و بدون تخریب، تست خودکار و مستندات دوزبانه.

**English:** A professional startup launcher for Termux. On every new shell choose **Termux**, a real **Ubuntu (proot-distro)** session, the Ubuntu installer/patcher, or the full `avid` management hub — with a clean responsive UI, arrow-key menus, a non-destructive idempotent installer, automated tests and bilingual docs.

```text
┌═════════════════════════════════┐  ┌═════════════════════════════════┐
│         \           /           │  │            ●███████●            │
│          \  _____  /            │  │         ███         ███         │
│           ██████████            │  │        ██             ██        │
│         ██████████████          │  │      ●█                 █●      │
│        ██▓▓▓▓▓▓▓▓▓▓▓▓██         │  │      ██        ●        ██      │
│        ██  ▓▓▓▓▓▓  ▓▓██         │  │      ██                 ██      │
│        ██▓▓▓▓▓▓▓▓▓▓▓▓██         │  │      ██     ●     ●     ██      │
│       ▀████████████████         │  │      ●█                 █●      │
│       █▀  ████████  ▀█          │  │        ██             ██        │
│       █▀  ████████  ▀█          │  │         ███         ███         │
│          ███    ███             │  │            ●███████●            │
│             TERMUX              │  │             UBUNTU              │
│         Android · Linux         │  │      Linux · proot-distro       │
└═════════════════════════════════┘  └═════════════════════════════════┘

     Android 14 · 8 cores · RAM 8123 MiB · Ubuntu ✓ 2.1G

  ▸ 🐧 Termux
    ☣️ Ubuntu
    ⚙️ Ubuntu installer / patcher
    🧰 Avid Hub — full manager
    🚪 Normal Termux (plain bash)
```

---

## ⚡ نصب سریع / Quick install

```bash
pkg update -y && pkg install -y git
git clone https://github.com/AvidKiya/KiyaPro.git KiyaPro
cd KiyaPro
bash install.sh
```

### ⚡ نصب و راه‌اندازی با یک دستور / One-command install + full setup

```bash
curl -fsSL https://raw.githubusercontent.com/AvidKiya/KiyaPro/main/install-remote.sh | bash
```

همین یک دستور: دانلود از گیت‌هاب → نصب → **راه‌اندازی کامل** (اوبونتو + پچ + AIهای رایگان‌اول + پک صوتی فارسی + ابزارهای پایه).
بعد از کلون هم کافی است: `bash setup.sh` — یا هر وقت: `avid setup`

**English:** one command downloads, installs and fully sets up everything (Ubuntu, free-first AI CLIs, Persian voice pack, capability tools). See `docs/GITHUB_FA.md` to publish your own fork.

| AI CLI | Badge | مسیر رایگان / Free route |
|---|---|---|
| OpenCode | **[FREE★]** | مدل‌های رایگان داخلی بدون کلید و ورود — big-pickle، deepseek/glm/mimo-flash-free و… (`opencode models`) |
| GitHub Copilot | **[FREE*]** | پلن Copilot Free شامل CLI با اعتبار محدود و مدل خودکار |
| Aider | **[FREE*]** | مدل‌های `:free` در OpenRouter یا لوکال با Ollama |
| Gemini CLI | **[FREE*]** | کلید رایگان Gemini API (مدل‌های Flash) |
| Qwen Code | **[FREE*]** | OpenRouter ‏`:free` / پلن رایگان Groq / لوکال Ollama (OAuth رایگان تمام شده) |
| MiMo Code | **[PLAN]** | اشتراک Token Plan از ۶ دلار — آینه رایگانش داخل OpenCode هست |
| Claude Code | **[PAID]** | اشتراک Pro/API （لوکال با Ollama به‌صورت غیررسمی) |
| Codex (GPT) | **[PAID]** | ChatGPT Plus/API （لوکال با `--oss` رایگان) |

بج هزینه کنار همه AIها در منوی انتخاب نمایش داده می‌شود؛ کاتالوگ کامل: `avid ai free`

**ایجنت توانمند:** هر کاری بگویید (`avid agent "…"` یا صوتی) — اگر ابزارش نباشد داخل اوبونتو دانلود و نصب می‌کند و ادامه می‌دهد (`lib/capabilities.sh`).

**استارتاپ Kiya Pro:** با باز شدن ترمکس، منوی کلاسیک Kiya Pro می‌آید و دستیار Kiya **داخل همان منو** فعال است — بگویید «Kiya» یا در منو کلید `t` را بزنید و تایپ کنید تا گوشی، اوبونتو، AIها و ابزارها را کنترل کند؛ `q` برگشت به ترمکس معمولی. صفحه دستیار کامل: `avid assistant` — خاموش‌کردن گوش‌دادن در منو: `AK_KIYA_ASSISTANT_HOME=0`.

**آپدیت خودکار:** هر بار ترمکس باز می‌شود، Kiya Pro ریپوی پروژه را چک می‌کند (حداکثر هر ۲۴ ساعت)؛ اگر نسخه جدیدتر بود نشان می‌دهد و می‌پرسد آپدیت شود یا نه — یا با `AK_UPDATE_AUTO=1` خودش آپدیت می‌کند. چک دستی هر وقت: `avid checkupdate`

**نمایش فارسی در ترمکس:** ترمکس حروف فارسی را برعکس و جدا جدا نشان می‌دهد (چون موتور شکل‌دهی عربی ندارد) — Kiya Pro از نسخه ۴.۴ متن فارسی همه منوها و پیام‌ها را خودکار به فرم نمایشی درست تبدیل می‌کند تا خوانا دیده شوند. برای بهترین نتیجه یک فونت فارسی (مثل Vazirmatn) را در مسیر `~/.termux/font.ttf` بگذارید و ترمکس را باز کنید. خاموش‌کردن اصلاح: `AK_FA_RESHAPE=0`. زبان پیش‌فرض محیط و صدا فارسی است (`AK_UI_LANG=fa`، `AK_VOICE_LANG=fa`).

**🧰 ابزار های من:** یک منوی کامل و دسته‌بندی‌شده از ابزارهای معروف ترمکس — برنامه‌نویسی (Python، Node، Git، Neovim، Go، Rust…)، امنیت و تست نفوذ (Nmap، SQLMap، Hydra، Nikto، Gobuster، John، Metasploit…)، شبکه و دانلود، ابزارهای اندروید (ADB، Scrcpy، Apktool، JADX) و کاربردی‌ها (Htop، Ranger، Fzf، Neofetch…). هر ابزار را انتخاب کنید: نصب و اجرا می‌شود.


بعد Termux را ببندید و دوباره باز کنید — یا اگر داخل fish هستید، طبق دستور installer عمل کنید (`exec bash -i`).

**اولین بار:** گزینه‌ی **۳** را یک بار انتخاب کنید تا Ubuntu نصب و پچ شود؛ بعد گزینه‌ی **۲** شل واقعی اوبونتو را باز می‌کند.

> 📖 راهنمای کامل فارسی: [docs/README.fa.md](docs/README.fa.md) · English guide: [docs/README.en.md](docs/README.en.md)

### گزینه‌های نصب / Installer options

| گزینه | توضیح |
|---|---|
| `--minimal` | فقط پکیج‌های ضروری (بدون fish و ابزارهای سنگین) |
| `--no-fish` / `--with-fish` | فعال/غیرفعال کردن fish + Oh My Fish + تم batman |
| `--skip-pkg` | رد کردن `pkg` (تست/CI یا نصب دستی پکیج‌ها) |
| `--dry-run` | نمایش همه‌ی کارها بدون انجام واقعی |
| `--yes` | تأیید خودکار `pkg upgrade` |
| `--force-config` | بازنویسی کانفیگ (پیش‌فرض: کانفیگ شما دست‌نخورده می‌ماند) |

---

## ✨ امکانات / Features

- **صفحه‌ی شروع به سبک neofetch** — لوگوی Android/Termux سمت چپ و مشخصاتش سمت راست (OS/Device/ROM/Baseband/Kernel/Uptime/CPU/GPU/RAM/Battery/Shell) و کنارش بلوک Ubuntu؛ با انتخاب هر محیط، اسپلش fetch همان سیستم با پالت رنگ نشان داده می‌شود (قابل تنظیم با `AK_SHOW_SPLASH`)
- **منوی استارتاپ هوشمند** — بنر ریسپانسیو (وسط‌چین، گرادیان true-color)، پنل اطلاعات دستگاه (اندروید، رم، باتری، آپتایم، فضای دیسک)، منوی **↑↓ جهت‌دار** با fallback عددی خودکار، و شمارش معکوس اختیاری با لغو با هر کلید
- **Ubuntu واقعی با proot-distro** — تشخیص نصب با چک فایل‌سیستم (بدون `login` کند در هر چک)، نصب/حذف/نصب‌مجدد با تأیید تایپی، bind اختیاری `~/` به `/root/termux-home`
- **پچر ماژولار اوبونتو** (`scripts/ubuntu-patch.sh`) — اسکریپت داخل خود اوبونتو اجرا می‌شود (بدون quoting جهنمیِ رشته‌های تو‌در‌تو)، با چک‌لیست تأیید نهایی: Node.js ≥ 20، فیکس PATH دائمی، fish/OMF/batman، و ۸ CLI هوش مصنوعی انتخابی (MiMo ✔ پیش‌فرض، OpenCode، Claude Code، Codex (GPT)، Gemini، Aider، Qwen، Copilot)
- **هاب `avid`** — مدیریت Termux، اوبونتو، ابزارهای AI، پک توسعه، پک‌های امنیت سایبری (فقط با تأیید AUTHORIZED)، بکاپ، لاگ و تنظیمات
- **ایجنت صوتی** (`avid voice`) — 🎙️ حرف بزن: ضبط با میکروفون، تبدیل گفتار به متن آفلاین فارسی (Vosk) یا اندروید، اجرای ایجنت موبایل با تأیید تو، جواب صوتی با TTS
- **CLI→API پروایدر** (`avid api`) — گوشی شما یک API شبیه OpenAI روی پورت ۸۷۶۶ می‌شود؛ مدل‌ها به CLIهای داخل Ubuntu یا مستقیم به APIهای دیگر (`api:<model>` با کلیدهای `ai.env`) روت می‌شوند — جزئیات: [docs/AI_PROVIDER.md](docs/AI_PROVIDER.md)
- **Toolkit کامل** (`avid toolkit`) — ابزار برنامه‌نویسی و تست نفوذ در سه حالت: دستی (پک‌ها + helperهای nmap/dig/curl/SSL با اعتبارسنجی ورودی)، AI (تسک آزاد با CLIهای headless) و ایجنت خودکار در `/root/agent-workspace`
- **ایجنت موبایل** (`avid phone`) — کنترل گوشی با زبان طبیعی از طریق Termux:API (باتری/نوتیف/دوربین/لوکیشن/کلیپ‌بورد/صدا/روشنایی...) با تأیید انسانی برای هر اکشن — جزئیات: [docs/PHONE_AGENT.md](docs/PHONE_AGENT.md)
- **وب‌داشبورد محلی فقط‌خواندنی** — فقط Python stdlib (بدون Flask/pip)، روی `127.0.0.1:8765`، بدون اجرای هیچ دستوری از سمت کلاینت
- **doctor / health-check** سریع — وضعیت همه‌ی ابزارها، فایل‌ها و کانتینر را بدون login اضافی گزارش می‌دهد
- **نصب امن و idempotent** — `~/.bashrc` هرگز از صفر بازنویسی نمی‌شود؛ فقط یک بلوک مشخص‌شده اضافه/به‌روز می‌شود با بکاپ timestamp‌دار. کانفیگ کاربر پاک نمی‌شود. اجرای دوباره‌ی installer بی‌خطر است
- **تست و CI** — ۶۷ تست خودکار (نصب mock‌شده‌ی Termux، idempotency، منو، وب‌داشبورد، uninstall) + ShellCheck در GitHub Actions
- **دوزبانه** — مستندات کامل فارسی و انگلیسی، منوی قابل‌تنظیم `AK_UI_LANG=en|fa`

### چه چیزی نسبت به نسخه‌ی اصلی درست شد؟ / Fixed vs. the original

| مشکل نسخه‌ی اصلی | وضعیت در PRO |
|---|---|
| پوشه‌ی `web/` در installer صدا زده می‌شد ولی در repo نبود → نصب fail | ✅ وب‌داشبورد کامل و self-contained پیاده شد |
| `~/.bashrc` از صفر بازنویسی می‌شد (خطر از دست رفتن تنظیمات) | ✅ فقط بلوک مشخص‌شده، با بکاپ |
| کانفیگ کاربر هنگام نصب پاک می‌شد | ✅ حفظ می‌شود (`--force-config` برای بازنویسی عمدی) |
| هر status-check یک `proot-distro login` کامل می‌زد (کند) | ✅ چک فایل‌سیستم rootfs |
| اسکریپت‌های اوبونتو رشته‌های inline تو‌در‌تو با quoting شکننده | ✅ فایل‌های مجزا که داخل rootfs کپی و اجرا می‌شوند |
| خروج از fish/Ubuntu کل سشن Termux را می‌بست | ✅ سشن‌ها child process هستند؛ خروج برمی‌گردید به شل معمولی |
| بنر ثابت با تراز به‌هم‌ریخته در عرض‌های مختلف | ✅ ریسپانسیو، وسط‌چین، unicode-aware، truncate در موبایل |

---

## 🧭 منوی استارتاپ / Startup menu

| # | گزینه | کار |
|---|---|---|
| 1 | 🐧 Termux | بنر Termux + ورود به fish (اگر فعال باشد) |
| 2 | ☣️ Ubuntu | شل واقعی اوبونتو (fish اگر باشد، وگرنه bash) |
| 3 | ⚙️ Ubuntu installer / patcher | نصب، نصب+پچ، پچ مجدد، نصب از صفر |
| 4 | 🧰 Avid Hub | هاب کامل مدیریتی (`avid`) |
| 5 | 🚪 Normal Termux | bash معمولی، بدون هیچ دردسری |

کلیدها: `↑`/`↓` یا `j`/`k` حرکت، `Enter` انتخاب، `q` خروج به bash معمولی، اعداد ۱ تا ۹ پرش سریع.

## ⌨️ دستور `avid`

```bash
avid                 # هاب تعاملی
avid ubuntu info     # وضعیت کانتینر اوبونتو
avid ubuntu shell    # ورود به اوبونتو
avid ai mimo         # نصب/تعمیر MiMo Code
avid ai opencode     # نصب/تعمیر OpenCode
avid ai codex        # نصب Codex — OpenAI GPT CLI
avid ai status       # وضعیت همه‌ی AI CLIها
avid logos           # نمایش لوگوهای Android/Termux + Ubuntu
avid splash ubuntu   # اسپلش لوگو + مشخصات Ubuntu
avid api             # پروایدر API (CLI→/v1) روی پورت 8766
avid phone           # ایجنت موبایل و کنترل گوشی
avid voice agent     # 🎙️ حرف بزن — ایجنت انجام بده
avid toolkit         # برنامه‌نویسی + تست نفوذ (دستی/AI/ایجنت)
avid dev             # پک توسعه داخل اوبونتو
avid cyber recon     # پک Recon (با تأیید AUTHORIZED)
avid health          # doctor
avid web             # وب‌داشبورد روی 127.0.0.1:8765
avid backup          # بکاپ کانفیگ و bashrc
avid config          # ویرایش کانفیگ
avid help            # راهنمای کامل
```

## ⚙️ کانفیگ / Configuration

فایل `~/.termux-avid-kiya/config` — نمونه‌ی کامل با توضیح در [`config.example`](config.example). مهم‌ترین‌ها:

```bash
AK_UI_LANG="fa"              # fa (default) | en
AK_UBUNTU_DISTRO="ubuntu"
AK_MENU_TIMEOUT="0"          # شمارش معکوس استارت (0 = صبر)
AK_DEFAULT_ACTION="termux"   # termux | ubuntu | plain
AK_SHOW_WEATHER="0"          # پنل هوای wttr.in
AK_INSTALL_MIMO="1"          # نصب MiMo هنگام پچ اوبونتو
AK_INSTALL_OPENCODE="0"      # OpenCode
AK_INSTALL_CODEX="0"         # Codex — OpenAI GPT CLI
AK_SHOW_SPLASH="1"             # اسپلش fetch هنگام ورود به محیط
AK_API_HOST="127.0.0.1"        # پروایدر API فقط لوکال
AK_API_PORT="8766"
AK_INSTALL_CLAUDE="0"        # Claude Code
AK_BIND_TERMUX_HOME="0"      # bind کردن ~ به /root/termux-home
```

## 🗑️ حذف / Uninstall

```bash
bash uninstall.sh            # حذف بلوک bashrc + fish hook (با پرسش)
bash uninstall.sh --purge    # + حذف کامل پوشه‌ی اپ
bash uninstall.sh --purge --remove-ubuntu   # + حذف کانتینر اوبونتو (با تایپ REMOVE)
```

## 🔄 به‌روزرسانی / Update

```bash
bash update.sh               # git pull + نصب مجدد امن (کانفیگ حفظ می‌شود)
```

## 🧪 توسعه / Development

```bash
bash tests/run_tests.sh      # ۶۷ تست: سینتکس، ShellCheck (اگر باشد)، نصب mock، منو، وب، uninstall
```

ساختار پروژه و تصمیم‌های معماری: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) ·
مشکلات رایج: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) ·
مشارکت: [CONTRIBUTING.md](CONTRIBUTING.md)

## 📚 مستندات / Documentation

- [راهنمای فارسی](docs/README.fa.md)
- [English Guide](docs/README.en.md)
- [معماری](docs/ARCHITECTURE.md) · [Troubleshooting](docs/TROUBLESHOOTING.md) · [Web dashboard](web/README.md)
- [AI Provider (CLI→API)](docs/AI_PROVIDER.md) · [Phone Agent](docs/PHONE_AGENT.md) · [نقشه‌ی راه کامل دسترسی ۰ تا ۱۰۰](docs/ROADMAP_FA.md)

## 📄 لایسنس / License

MIT — [LICENSE](LICENSE). این پروژه بازنویسی تمیز و آموزشی از کانسپت پروژه‌ی [AvidKiya/Termux-Ubuntu-Launcher](https://github.com/AvidKiya/Termux-Ubuntu-Launcher) است.

> ⚠️ پک‌های امنیت سایبری فقط برای سیستم‌های خودتان، محیط‌های CTF/Lab یا اهدافی که مجوز کتبی تست دارید. مسئولیت استفاده با خودتان است.
