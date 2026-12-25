# راهنمای فارسی — Kiya Pro

لانچر استارتاپ برای **Termux** که موقع باز شدن هر سشن جدید، یک منوی تمیز و ریسپانسیو نشان می‌دهد تا بین این‌ها انتخاب کنید:

1. 🐧 **Termux** — محیط خود Termux (با fish و تم batman اگر فعال باشد)
2. ☣️ **Ubuntu** — یک شل واقعی اوبونتو داخل گوشی با `proot-distro`
3. ⚙️ **Ubuntu installer / patcher** — نصب اوبونتو + ابزارهای توسعه + فیکس PATH + ابزارهای AI
4. 🧰 **Avid Hub** — هاب مدیریتی کامل با دستور `avid`
5. 🚪 **Normal Termux** — bash معمولی بدون منو

---

## صفحه‌ی شروع و لوگوها

اولین چیزی که در ترموکس می‌بینید، صفحه‌ی شروع با **دو لوگو** است: ربات **Android/Termux** (سبز) در کنار لوگوی **Ubuntu** (حلقه‌ی دوستی نارنجی) — در صفحه‌های باریک موبایل روی هم چیده می‌شوند. زیر آن‌ها یک نوار وضعیت خلاصه (نسخه اندروید، هسته‌ها، رم، وضعیت Ubuntu) و بعد منوی انتخاب محیط می‌آید.

با انتخاب هر محیط، **اسپلش اختصاصی خودش** نشان داده می‌شود:

- انتخاب **Termux** → لوگوی Android/Termux + مشخصات سیستم Termux/اندروید (نسخه اندروید، مدل گوشی، کرنل، رم، باتری، فضای دیسک، وضعیت Ubuntu)
- انتخاب **Ubuntu** → لوگوی Ubuntu + مشخصات Ubuntu (نام و نسخه از `/etc/os-release`، حجم کانتینر، کرنل هاست، معماری، شل، و وضعیت هر ۸ CLI هوش مصنوعی)

این رفتار با `AK_SHOW_SPLASH="0"` خاموش و با `AK_SPLASH_PAUSE="1"` متوقف‌شدنی (تا فشردن Enter) می‌شود. پیش‌نمایش در هر زمان:

```bash
avid logos           # فقط دو لوگو
avid splash termux   # اسپلش ترموکس + مشخصات
avid splash ubuntu   # اسپلش اوبونتو + مشخصات
```

## نصب

```bash
pkg update -y
pkg install -y git
git clone <آدرس-ریپو> KiyaPro
cd KiyaPro
bash install.sh
```

بعد Termux را کامل ببندید و دوباره باز کنید. اگر الان داخل fish هستید دستور `source ~/.bashrc` را نزنید؛ به‌جایش:

```bash
exec bash -i
```

### گزینه‌های installer

```bash
bash install.sh --help
```

| گزینه | توضیح |
|---|---|
| `--minimal` | نصب حداقلی: فقط پکیج‌های ضروری، بدون fish |
| `--no-fish` | بدون fish و Oh My Fish |
| `--with-fish` | fish + Oh My Fish + تم batman (پیش‌فرض) |
| `--skip-pkg` | رد کردن مرحله‌ی `pkg` (مناسب تست یا وقتی پکیج‌ها از قبل نصب‌اند) |
| `--dry-run` | شبیه‌سازی: فقط نشان می‌دهد چه کارهایی انجام می‌شود |
| `--yes` | تأیید خودکار آپگرید Termux |
| `--force-config` | بازنویسی کانفیگ از فایل نمونه (پیش‌فرض کانفیگ فعلی شما حفظ می‌شود) |

### نکته‌ی امنیتی مهم درباره‌ی نصب

برخلاف نسخه‌ی قبلی، این installer فایل `~/.bashrc` شما را **از صفر بازنویسی نمی‌کند**. فقط یک بلوک مشخص‌شده اضافه می‌کند:

```bash
# >>> AVID_KIYA_LAUNCHER >>>
...
# <<< AVID_KIYA_LAUNCHER <<<
```

قبل از هر تغییر هم یک بکاپ با اسم `~/.bashrc.pre-avid-YYYYMMDD-HHMMSS` گرفته می‌شود. اجرای installer به‌صورت مکرر کاملاً بی‌خطر است (idempotent).

---

## اولین اجرا و نصب اوبونتو

1. Termux را باز کنید → منوی لانچر می‌آید.
2. اولین بار عدد **۳** (Ubuntu installer / patcher) را بزنید و «Install + patch» را انتخاب کنید.
   - اوبونتو با `proot-distro` دانلود و نصب می‌شود (حدود ۲۰۰ مگابایت، اینترنت لازم است).
   - بعد ابزارهای پایه، Node.js جدید، fish/OMF و — اگر در کانفیگ فعال باشد — MiMo Code نصب می‌شوند.
3. بعد از آن هر بار با گزینه‌ی **۲** وارد شل واقعی اوبونتو می‌شوید.

> اگر فقط می‌خواهید اوبونتو خام داشته باشید، در منوی installer گزینه‌ی «Install Ubuntu» را بزنید و پچ را رد کنید — بعداً هر وقت خواستید با «Patch / repair only» تکمیلش کنید.

---

## منوی استارتاپ

- حرکت با `↑`/`↓` (یا `j`/`k`)، انتخاب با `Enter`، خروج با `q`
- اگر ترمینال جهت‌دار پشتیبانی نکند (مثلاً خروجی pipe شده)، منو خودکار به حالت عددی برمی‌گردد
- با `AK_MENU_TIMEOUT` می‌توانید شمارش معکوس بگذارید؛ هر کلیدی بزنید منو می‌ماند، وگرنه اکشن پیش‌فرض اجرا می‌شود
- خروج از fish یا اوبونتو شما را به همان شل Termux برمی‌گرداند (سشن‌ها child process‌اند، نه `exec`)

## دستور `avid` — هاب مدیریتی

```bash
avid                    # منوی اصلی تعاملی
avid ubuntu             # مدیریت اوبونتو
avid ubuntu shell       # ورود به اوبونتو
avid ubuntu info        # وضعیت و حجم کانتینر
avid ubuntu patch       # پچ/تعمیر اوبونتو
avid termux             # ابزارهای Termux
avid ai                 # ابزارهای هوش مصنوعی
avid ai mimo            # نصب/تعمیر MiMo Code
avid ai claude          # نصب Claude Code
avid ai gemini          # نصب Gemini CLI
avid ai aider           # نصب Aider
avid ai opencode        # نصب/تعمیر OpenCode
avid ai codex           # نصب Codex — OpenAI GPT CLI
avid ai status          # وضعیت همه‌ی AI CLIها داخل Ubuntu
avid ai all             # نصب همه
avid dev                # پک توسعه داخل اوبونتو
avid cyber              # منوی آزمایشگاه امنیت (مجاز)
avid cyber recon        # پک Recon
avid cyber health       # چک کردن ابزارهای امنیتی نصب‌شده
avid health             # گزارش سلامت کامل سیستم (doctor)
avid web                # وب‌داشبورد محلی
avid backup             # بکاپ گرفتن از کانفیگ و bashrc
avid config             # ویرایش فایل کانفیگ
avid logs               # دیدن لاگ‌ها
avid version            # نسخه
avid help               # راهنمای دستورات
```

دستورات تک‌مرحله‌ای مثل `avid health` و `avid ubuntu info` قابل استفاده در اسکریپت هم هستند.

---

## کانفیگ

فایل کانفیگ در `~/.termux-avid-kiya/config` قرار دارد و installer آن را از روی [`config.example`](../config.example) می‌سازد. مهم‌ترین تنظیمات:

```bash
AK_NAME="Kiya Pro"              # نام نمایشی در بنرها
AK_UI_LANG="en"                  # زبان منو: en یا fa
AK_UBUNTU_DISTRO="ubuntu"        # نام توزیع proot-distro
AK_STARTUP_MENU="1"              # نمایش منوی استارتاپ (0 یعنی هیچ‌وقت)
AK_MENU_TIMEOUT="0"              # ثانیه تا اجرای خودکار (0 یعنی صبر کن)
AK_DEFAULT_ACTION="termux"       # اکشن پیش‌فرض تایم‌اوت: termux | ubuntu | plain
AK_ARROW_MENU="1"                # منوی جهت‌دار (0 یعنی همیشه عددی)
AK_GRADIENT="1"                  # گرادیان رنگی بنر
AK_SHOW_SYSTEM_INFO="1"          # پنل اطلاعات دستگاه
AK_SHOW_WEATHER="0"              # نمایش هوای wttr.in
AK_WTTR_LOCATION="36.46,52.86"   # موقعیت هوا (مختصات یا نام شهر)
AK_AUTO_FISH_AFTER_TERMUX="1"    # ورود خودکار به fish در Termux
AK_AUTO_FISH_AFTER_UBUNTU="1"    # ورود خودکار به fish در Ubuntu
AK_INSTALL_FISH_OMF="1"          # نصب fish/OMF/batman در Ubuntu هنگام پچ
AK_INSTALL_MIMO="1"              # نصب MiMo Code هنگام پچ
AK_INSTALL_OPENCODE="0"          # نصب OpenCode هنگام پچ
AK_INSTALL_CODEX="0"             # نصب Codex (GPT) هنگام پچ
AK_SHOW_SPLASH="1"               # نمایش اسپلش لوگو+مشخصات هنگام ورود
AK_INSTALL_CLAUDE="0"            # نصب Claude Code هنگام پچ
AK_INSTALL_GEMINI="0"            # نصب Gemini CLI هنگام پچ
AK_INSTALL_AIDER="0"             # نصب Aider هنگام پچ
AK_BIND_TERMUX_HOME="0"          # دسترسی Ubuntu به فایل‌های Termux در /root/termux-home
AK_WEB_HOST="127.0.0.1"          # وب‌داشبورد فقط لوکال
AK_WEB_PORT="8765"
```

برای غیرفعال کردن موقت لانچر در یک سشن خاص:

```bash
export AK_NO_LAUNCHER=1
```

## پروایدر API — گوشی به‌عنوان سرور AI

```bash
avid api
# http://127.0.0.1:8766/v1  (OpenAI-compatible: /v1/models و /v1/chat/completions)
```

CLIهای نصب‌شده داخل Ubuntu (Claude، OpenCode، Codex، Gemini، MiMo، Aider، Qwen، Copilot) از این API قابل صدا زدن می‌شوند و مدل‌های مستقیم (`api:<model>`) با کلیدهای فایل `ai.env` به APIهای دیگر (OpenAI/OpenRouter/...) وصل می‌شوند. ویرایش کلیدها: `avid ai providers`. راهنمای کامل: [AI_PROVIDER.md](AI_PROVIDER.md)

## Toolkit و ایجنت موبایل

- `avid toolkit` — ابزار برنامه‌نویسی و تست نفوذ در سه حالت دستی / AI / ایجنت
- `avid phone` — کنترل گوشی با Termux:API؛ حالت ایجنت با زبان طبیعی و تأیید شما برای هر اکشن. راهنما: [PHONE_AGENT.md](PHONE_AGENT.md)
- `avid voice agent` — 🎙️ با صدا حرف بزن؛ ایجنت انجام می‌دهد و جواب را هم با صدا می‌خواند (Vosk آفلاین فارسی). نقشه‌ی راه کامل دسترسی گوشی: [ROADMAP_FA.md](ROADMAP_FA.md)

## وب‌داشبورد

```bash
avid web
# http://127.0.0.1:8765
```

داشبورد **فقط‌خواندنی** است: وضعیت سیستم، نصب بودن اوبونتو و MiMo، و ابزارهای Termux را نشان می‌دهد و هیچ دستوری از مرورگر اجرا نمی‌کند. فقط به کتابخانه‌ی استاندارد Python نیاز دارد (Flask لازم نیست). جزئیات: [web/README.md](../web/README.md)

## سلامت سیستم (Doctor)

```bash
avid health
```

مواردی مثل وجود دستورات لازم (`pkg`، `proot-distro`، `curl`)، فایل کانفیگ، بلوک bashrc، نصب بودن اوبونتو و MiMo، و فضای خالی دیسک را با علامت‌های `OK / WARN / FAIL` گزارش می‌کند.

## بکاپ و لاگ

- بکاپ‌ها در `~/.termux-avid-kiya/backups/`
- لاگ‌ها در `~/.termux-avid-kiya/logs/avid.log`
- بکاپ‌های خودکار installer/uninstaller برای `~/.bashrc` و کانفیگ با پسوند `.pre-avid-تاریخ`

## به‌روزرسانی

از داخل پوشه‌ی پروژه (git clone):

```bash
bash update.sh
```

این دستور `git pull --ff-only` می‌زند و installer را دوباره اجرا می‌کند؛ کانفیگ و bashrc شما دست‌نخورده می‌مانند.

## حذف

```bash
bash uninstall.sh                 # حذف امن: بلوک bashrc و هوک fish برداشته می‌شود
bash uninstall.sh --purge         # + حذف کامل پوشه‌ی اپلیکیشن
bash uninstall.sh --purge --remove-ubuntu
```

حذف اوبونتو فقط با پرچم `--remove-ubuntu` و تایپ کلمه‌ی `REMOVE` انجام می‌شود و همیشه اختیاری است.

## ابزارهای داخل اوبونتو (پچر)

پچر (`scripts/ubuntu-patch.sh`) داخل خود اوبونتو اجرا می‌شود و این کارها را می‌کند:

- `apt update` و نصب ابزارهای پایه و توسعه (gcc، make، cmake، python3، git و…)
- فیکس دائمی PATH در `/etc/profile.d/avid-launcher.sh` و هوک fish
- به‌روزرسانی Node.js به نسخه‌ی ۲۲ اگر نسخه‌ی فعلی زیر ۲۰ باشد (نیاز MiMo/Claude/Gemini)
- fish + Oh My Fish + تم batman (اختیاری)
- نصب CLIهای هوش مصنوعی فعال در کانفیگ — MiMo، OpenCode، Claude Code، Codex (OpenAI GPT)، Gemini، Aider، Qwen و GitHub Copilot — و فیکس PATH و لینک کردن `mimo`/`opencode` در صورت نیاز
- جدول تأیید نهایی از همه‌ی ابزارهای نصب‌شده

پک‌های امنیتی (`avid cyber`) هم فقط روی سیستم‌های خودتان، محیط Lab/CTF یا اهدافی که **مجوز صریح** دارید استفاده کنید. قبل از هر پک از شما تایپ `AUTHORIZED` خواسته می‌شود.

## عیب‌یابی سریع

| مشکل | راه‌حل |
|---|---|
| منوی استارتاپ نمی‌آید | `AK_NO_LAUNCHER` ست نشده باشد، `AK_STARTUP_MENU="1"` باشد، و داخل bash باشید نه fish (برای fish: `exec bash -i`) |
| اوبونتو پیدا نمی‌شود | `avid ubuntu info` را بزنید؛ اگر نصب نیست گزینه‌ی ۳ منو |
| دستور `mimo` پیدا نمی‌شود | `avid ai mimo` را بزنید و داخل اوبونتو `which mimo` بگیرید |
| بنر به‌هم‌ریخته است | فونت ترمینال را یونیکد کنید؛ یا `AK_GRADIENT="0"` |
| منوی جهت‌دار اذیت می‌کند | در کانفیگ `AK_ARROW_MENU="0"` |
| می‌خواهم bashrc قبلی‌ام برگردد | فایل `~/.bashrc.pre-avid-*` را جایگزین کنید |

راهنمای کامل‌تر: [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
