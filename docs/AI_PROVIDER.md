# AI Provider — تبدیل CLI به API | CLI → API Provider

**ایده:** گوشی شما مثل یک پروایدر AI عمل می‌کند. CLIهای نصب‌شده داخل Ubuntu
(Claude، OpenCode، Codex، Gemini، MiMo، Aider، Qwen، Copilot) به یک API شبیه
OpenAI تبدیل می‌شوند تا هر کلاینتی که از API پشتیبانی می‌کند (curl، پایتون،
Continue، اسکریپت‌های خودتان و...) از طریق گوشی شما مدل اجرا کند.

**Idea:** your phone acts as an AI provider. The AI CLIs installed inside
Ubuntu are exposed as an OpenAI-compatible HTTP API, so any API client can
run models through your phone.

---

## شروع سریع / Quick start

```bash
avid ai opencode      # نصب یک CLI (اولین بار، داخل Ubuntu)
avid ai run-opencode  # اولین اجرا: لاگین/API key طبق راهنمای خود ابزار
avid api              # اجرای سرور پروایدر
```

سرور روی `http://127.0.0.1:8766/v1` (پیش‌فرض) گوش می‌دهد. تنظیمات در
`~/.termux-avid-kiya/config`:

```bash
AK_API_HOST="127.0.0.1"   # فقط لوکال (پیش‌فرض امن)
AK_API_PORT="8766"
AK_API_TOKEN=""           # اگر هاست را به شبکه باز می‌کنید حتماً توکن بگذارید
AK_API_TIMEOUT="300"      # مهلت اجرای CLI به ثانیه
```

## اندپوینت‌ها / Endpoints

| مسیر | توضیح |
|---|---|
| `GET /healthz` | وضعیت سرور |
| `GET /v1/models` | مدل‌های در دسترس (CLIهای نصب‌شده + مدل‌های direct API) |
| `POST /v1/chat/completions` | چت — بدنه شبیه OpenAI: `{model, messages, stream}` |
| `POST /v1/chat/completions` با `"stream": true` | پاسخ SSE (یک تکه + `[DONE]`) |

## انتخاب مدل / Choosing a model

| مقدار `model` | مسیر اجرا |
|---|---|
| `opencode` / `claude` / `codex` / `gemini` / `mimo` / `aider` / `qwen` / `copilot` | اجرای headless همان CLI داخل Ubuntu با مدل پیش‌فرض خودش |
| `claude/claude-sonnet-4-5` یا `opencode/openrouter/..` | همان CLI با `--model <بخش بعد از /​>` |
| `api:gpt-4o-mini` | فراخوانی مستقیم API سمت سرور (OpenAI یا هر base سازگار) با کلید `ai.env` |
| هر نام ناشناخته‌ی دیگر (وقتی direct API فعال است) | fallback به direct API |

> نکته: هر CLI باید **قبلاً یک بار داخل Ubuntu لاگین/تنظیم** شده باشد
> (`avid ai run-claude` و...) وگرنه اجرای headless خطای auth می‌گیرد.
> MiMo در حالت headless آزمایشی است (فرمان `mimo run`).

## مثال‌ها / Examples

```bash
# لیست مدل‌ها
curl http://127.0.0.1:8766/v1/models

# چت با OpenCode
curl http://127.0.0.1:8766/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"opencode","messages":[{"role":"user","content":"بنویس: سلام دنیا به پایتون"}]}'

# چت با مدل مستقیم (OpenAI-compatible) — نیازمند ai.env
curl http://127.0.0.1:8766/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"api:gpt-4o-mini","messages":[{"role":"user","content":"hello"}]}'
```

با پایتون (هر کلاینت OpenAI-compatible):

```python
from openai import OpenAI
client = OpenAI(base_url="http://127.0.0.1:8766/v1", api_key="unused-or-token")
r = client.chat.completions.create(
    model="claude",
    messages=[{"role": "user", "content": "hello"}],
)
print(r.choices[0].message.content)
```

## کار با APIهای دیگر (مدل‌ها + پروایدرهای خارجی) / Other APIs

کلیدها در فایل `~/.termux-avid-kiya/ai.env` نگه داشته می‌شوند
(ویرایش: `avid ai providers`) — نمونه در `ai.env.example`:

```bash
OPENAI_API_KEY=sk-...
OPENAI_BASE_URL=https://api.openai.com/v1     # یا OpenRouter/Groq/Together/لوکال
AK_AI_MODELS=gpt-4o-mini,gpt-4o               # مدل‌های direct در /v1/models
ANTHROPIC_API_KEY=...
GEMINI_API_KEY=...
```

این فایل (chmod 600) داخل Ubuntu در `/root/.avid-launcher/ai.env` کپی و در
شل‌های bash لود می‌شود؛ پس:

- **Aider** با هر مدل OpenAI-compatible کار می‌کند:
  `aider --model openai/gpt-4o-mini` (با `OPENAI_API_KEY` از ai.env)
- **OpenCode**: پچر اگر `opencode.json` نداشته باشید، یک پروایدر سفارشی
  `custom-openai` می‌سازد که از `{env:OPENAI_BASE_URL}` و
  `{env:OPENAI_API_KEY}` می‌خواند — مدل: `custom-openai/gpt-4o-mini`
  (در فایل کانفیگ OpenCode قابل ویرایش است)
- **Claude/Gemini/Codex** عمدتاً با حساب خودشان کار می‌کنند؛ در صورت پشتیبانی
  نسخه‌ی نصب‌شده، کلید API محیطی (`ANTHROPIC_API_KEY` / `GEMINI_API_KEY`)
  هم از همین فایل خوانده می‌شود.

## امنیت / Security

- پیش‌فرض فقط `127.0.0.1` است. اگر `AK_API_HOST` را `0.0.0.0` کنید،
  **حتماً** `AK_API_TOKEN` بگذارید و با هدر
  `Authorization: Bearer <token>` صدا بزنید؛ وگرنه هرکسی در شبکه می‌تواند
  از CLIهای شما استفاده کند.
- سرور فقط این ابزارهای مشخص را اجرا می‌کند؛ ورودی کاربر مستقیم به شل
  تزریق نمی‌شود (پرامپت از فایل خوانده می‌شود).
- برای تست نفوذ/برنامه‌نویسی از طریق API، همان قواعد اخلاقی: فقط سیستم‌های
  خودتان یا اهداف دارای مجوز.
