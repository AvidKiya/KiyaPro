# 🚀 انتشار پروژه روی گیت‌هاب و نصب با یک دستور

## ۱) گذاشتن پروژه روی اکانت خودتان

روش الف — از ترمکس/کامپیوتر (کامل‌ترین مسیر):

```bash
cd KiyaPro
git init -b main
git add .
git status            # چک کنید ai.env یا کانفیگ شخصی داخلش نباشد (.gitignore جلویش را می‌گیرد)
git commit -m "Kiya Pro v4.4.2"
```

1. در github.com یک ریپوی **خالی** بسازید با نام:
   `KiyaPro` (گزینه‌های README/.gitignore را تیک نزنید)
2. دستوراتی که خود گیت‌هاب می‌دهد را اجرا کنید؛ معمولاً:

```bash
git remote add origin https://github.com/AvidKiya/KiyaPro.git
git push -u origin main
```

روش ب — بدون گیت روی کامپیوتر: در صفحه ریپو روی **uploading an existing file**
بزنید، فایل‌های پوشه پروژه (یا محتوای زیپ) را بکشید و رها کنید، بعد Commit.

> ⚠️ هرگز این فایل‌ها را کامیت نکنید: `ai.env`، `config` شخصی، توکن‌ها.
> `.gitignore` پروژه این‌ها را مسدود کرده است.

## ۲) نصب برای خودتان یا هر کسی — فقط یک دستور

```bash
curl -fsSL https://raw.githubusercontent.com/AvidKiya/KiyaPro/main/install-remote.sh | bash
```

این یک دستور: سورس را دانلود می‌کند → نصب می‌کند → **راه‌اندازی کامل** انجام می‌دهد
(اوبونتو + پچ + AIهای رایگان‌اول + پک صوتی فارسی + ابزارهای پایه).

گزینه‌ها:

```bash
# فقط فایل‌ها نصب شود، بدون setup کامل:
KIYA_SETUP=0 bash -c "$(curl -fsSL <url بالا>)"

# همه AIها به‌جای مجموعه رایگان‌اول:
… | bash -s -- --ai-all
```

## ۳) اگر از قبل پروژه را کلون کرده‌اید

```bash
git clone https://github.com/AvidKiya/KiyaPro.git
cd KiyaPro
bash setup.sh            # یک دستور = نصب + راه‌اندازی کامل
```

و بعد از نصب، هر وقت خواستید: `kiya setup` (نصب مجدد/تکمیل بخش‌های جاافتاده).

## ۴) انتشار نسخه (Release)

1. در گیت‌هاب: **Releases ← Draft a new release**، تگ بزنید `v4.4.2`
2. فایل زیپ `KiyaPro.zip` را به‌عنوان Asset ضمیمه کنید
   (از همین پوشه بسازید: `zip -qr KiyaPro.zip KiyaPro -x '*/.git/*'`)
3. تست خودکار (CI) روی هر پوش یک تست ShellCheck + تست‌های پروژه را اجرا می‌کند:
   `.github/workflows/ci.yml`

## ۵) آپدیت کاربران فعلی

```bash
kiya update        # از update.sh پروژه (اگر داخل ریپو کلون شده‌اید: git pull)
```
