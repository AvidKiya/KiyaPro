# Phone Agent — ایجنت هوشمند موبایل | Smart Mobile Agent

**ایده:** با زبان طبیعی (فارسی یا انگلیسی) به موبایل بگویید «باتری رو نشون بده»،
«یه نوتیف بفرست: بکاپ تموم شد»، «عکس با دوربین جلو بگیر» — ایجنت یک **اکشن
مجاز مشخص** پیشنهاد می‌دهد، شما تأیید می‌کنید، و Termux آن را اجرا می‌کند.

**Idea:** tell your phone in natural language ("show battery status",
"send a notification: backup done", "take a photo") — the agent proposes
ONE allowlisted action, you confirm, Termux executes it.

```
📱 شما: «وضعیت باتری و وای‌فای رو بگو»
   └─▶ MiMo/OpenCode (داخل Ubuntu): {"action":"status"}
        └─▶ نمایش پیشنهاد → تأیید شما → اجرای Termux:API → نتیجه روی صفحه
```

## نیازمندی‌ها / Requirements

1. اپلیکیشن **Termux:API** (نسخه F-Droid یا GitHub — نسخه Play کار نمی‌کند)
2. پکیج Termux:
   ```bash
   pkg install termux-api
   ```
3. مجوزهای اندروید هر قابلیت (نوتیفیکیشن، دوربین، لوکیشن...) هنگام اولین استفاده.

بدون Termux:API، منوها باز می‌شوند ولی هر اکشن با پیام راهنما رد می‌شود.

## استفاده / Usage

```bash
avid phone                 # منوی ایجنت موبایل + وضعیت فعلی گوشی
avid phone status          # باتری/دستگاه/وای‌فای/روشنایی/صدا/ذخیره‌سازی
avid phone agent           # حالت ایجنت با OpenCode (پیش‌فرض)
avid phone agent claude    # ایجنت با Claude (یا mimo/codex/gemini/...)
avid phone toast "سلام"
avid phone notify "عنوان" "متن"
avid phone camera back     # تأیید جدا می‌گیرد
avid phone location gps    # تأیید جدا می‌گیرد
```

داخل حالت ایجنت، هر خط یک دستور است؛ `q` خروج. مثال دستورها:

```
باتری و وای‌فای رو نشون بده
یه تست بفرست: backup finished
یوتیوب رو باز کن            → open_app (نام پکیج را AI حدس می‌زند؛ تأیید با شما)
با دوربین جلو عکس بگیر
حجم صدا رو ببر بالا
روشنایی رو بذار رو 120
```

## اکشن‌های مجاز / Allowlisted actions

ایجنت **نمی‌تواند** شل دلخواه اجرا کند؛ فقط این اکشن‌های مشخص، با فیلدهای
JSON ساده (`title/text/message/url/value/package`):

`say`, `toast`, `notify`, `open_url`, `open_app`, `share`,
`clipboard_set`, `clipboard_get`, `wakelock_on/off`,
`volume_up/down/set`, `brightness`, `camera`, `location`,
`battery/device/wifi/status`

## مدل امنیتی / Safety model

- هر اکشن قبل از اجرا به شما نشان داده می‌شود و باید تأیید کنید.
- اکشن‌های حساس (دوربین، لوکیشن، خواندن کلیپ‌بورد) یک تأیید اضافه هم دارند؛
  در حالت غیرتعاملی (اسکریپت/کرون) فقط با `AK_PHONE_CONFIRM="1"` در کانفیگ
  اجرا می‌شوند و پیش‌فرض **رد** می‌شوند.
- خروجی AI به‌صورت JSON یک‌خطی پارس می‌شود؛ هر چیز دیگری «اکشن» محسوب نمی‌شود.
- مغز ایجنت داخل Ubuntu است (همان CLIهایی که در `avid ai` نصب کرده‌اید) و
  دست‌هایش سمت Termux با Termux:API — هیچ‌کدام به‌تنهایی کنترل کامل گوشی را
  ندارند.

## حالت صوتی / Voice mode

```bash
avid voice status     # وضعیت میکروفون / STT / TTS
avid voice install    # نصب موتور آفلاین Vosk (فارسی+انگلیسی) داخل Ubuntu
avid voice listen     # فقط گوش بده و متن رو نشون بده
avid voice say "سلام" # تست TTS
avid voice agent      # حلقه‌ی صوتی: حرف بزن ← ایجنت ← جواب صوتی
```

مسیر صدا: ضبط (`termux-microphone-record` یا sox) ← تبدیل گفتار به متن
(تشخیص اندروید اگر باشد، وگرنه Vosk آفلاین داخل Ubuntu) ← ایجنت موبایل
یک اکشن مجاز پیشنهاد می‌دهد و تو تأیید می‌کنی ← نتیجه با صدای بلند
خوانده می‌شود. تنظیمات: `AK_VOICE_LANG` (fa/en/auto)،
`AK_VOICE_SECONDS`، `AK_VOICE_TTS_LANG` در کانفیگ.
اگر میکروفون در دسترس نیست، از گزینه‌ی «Type task instead» در منوی صوتی
استفاده کن.

## عیب‌یابی / Troubleshooting

| مشکل | راه‌حل |
|---|---|
| همه اکشن‌ها می‌گویند «Termux:API missing» | اپ Termux:API را نصب کنید + `pkg install termux-api` + ری‌استارت Termux |
| دوربین/لوکیشن خطا می‌دهد | مجوز اندروید آن قابلیت را برای Termux:API بدهید |
| ایجنت جواب JSON نمی‌دهد | CLI انتخاب‌شده را یک‌بار دستی اجرا و لاگین کنید (`avid ai run-opencode`)؛ مدل‌های ضعیف‌تر گاهی متن اضافه می‌گویند که رد می‌شود |
| `avid phone agent` می‌گوید CLI نصب نیست | `avid ai <tool>` را بزنید |
