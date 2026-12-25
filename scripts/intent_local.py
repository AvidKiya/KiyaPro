#!/usr/bin/env python3
"""Kiya Pro — offline local intent parser (no AI CLI needed).

Reads a task (argv joined, or stdin) in Persian or English and prints
ONE phone-agent JSON line on stdout, or nothing when no rule matches
(the caller then falls back to the AI CLI). Values never contain
double quotes (the shell-side JSON parser is intentionally simple).

Examples:
  python3 intent_local.py "toast hello world"
  python3 intent_local.py "باتری و وای‌فای را بگو"
  echo "صدا را زیاد کن" | python3 intent_local.py
"""
import json
import re
import sys
from datetime import datetime


def clean(s: str) -> str:
    return s.replace('"', " ").replace("\n", " ").strip()


def emit(action, **fields):
    obj = {"action": action}
    for k, v in fields.items():
        if v not in (None, ""):
            obj[k] = clean(str(v))
    print(json.dumps(obj, ensure_ascii=False))
    return 0


def main() -> int:
    text = " ".join(sys.argv[1:]).strip()
    if not text:
        text = sys.stdin.read().strip()
    if not text:
        return 0
    t = text.lower()
    fa = text  # keep original case for fa extraction

    def after(*markers):
        for m in markers:
            if m in fa:
                tail = fa.split(m, 1)[1].strip(" :：-").strip()
                if tail:
                    return tail
            if m in t:
                tail = t.split(m, 1)[1].strip(" :：-").strip()
                if tail:
                    return tail
        return ""

    # ── info ──────────────────────────────────────────────
    if any(w in t or w in fa for w in ("battery", "باتری")) and \
       any(w in t or w in fa for w in ("wifi", "وای‌فای", "وای فای")):
        return emit("status")
    if "battery" in t or "باتری" in fa:
        return emit("battery")
    if "wifi" in t or "وای‌فای" in fa or "وای فای" in fa:
        return emit("wifi")
    if any(w in fa for w in ("ساعت", "چند است", "امروز چندم")) or "time" in t or "date" in t:
        now = datetime.now().strftime("%Y-%m-%d %H:%M")
        return emit("say", message=f"Now is {now}" if "time" in t else f"الان {now} است")

    # ── toast / say / notify ──────────────────────────────
    if "toast" in t:
        return emit("toast", message=after("toast") or "Avid agent")
    if "بگو" in fa and "سلام" in fa and len(fa.split()) <= 4:
        return emit("toast", message=after("بگو") or fa)
    m = re.search(r"^(?:بگو|پیام بده)[:\s]+(.+)$", fa)
    if m:
        return emit("toast", message=m.group(1))
    if "notify" in t or "یادآوری" in fa or "اعلان" in fa:
        msg = after("notify", "یادآوری کن", "یادآوری", "اعلان") or fa
        return emit("notify", title="Avid Agent", text=msg, message=msg)

    # ── general Ubuntu tasks (download / install / media / web) ──
    if any(w in t for w in ("youtube", "download", "install", "ffmpeg", "yt-dlp")) or \
       any(w in fa for w in ("دانلود", "نصب کن", "یوتیوب", "تبدیل کن")):
        return emit("ubuntu_task", message=text)

    # ── url ───────────────────────────────────────────────
    m = re.search(r"https?://\S+", text)
    if m:
        return emit("open_url", url=m.group(0))

    # ── volume / brightness / vibrate ─────────────────────
    if ("volume up" in t or "صدا را زیاد" in fa or "صدا رو زیاد" in fa
            or "بلندتر" in fa):
        return emit("volume_up")
    if ("volume down" in t or "صدا را کم" in fa or "صدا رو کم" in fa
            or "بی‌صدا" in fa or "بیصدا" in fa):
        return emit("volume_down")
    m = re.search(r"brightness[^0-9]*(\d{1,3})", t) or \
        re.search(r"روشنایی[^0-9]*(\d{1,3})", fa)
    if m:
        return emit("brightness", value=m.group(1))
    if "vibrate" in t or "بلرزان" in fa or "ویبره" in fa:
        return emit("vibrate", value="500")
    if "روشن نگه" in fa or "wake lock on" in t or "wakelock on" in t:
        return emit("wakelock_on")

    # ── camera / location / contacts ──────────────────────
    if "سلفی" in fa or "selfie" in t:
        return emit("camera", value="front")
    if "photo" in t or "عکس بگیر" in fa or "عکس" in fa:
        return emit("camera", value="back")
    if "location" in t or "مکان" in fa or "کجا هستم" in fa:
        return emit("location", value="gps")
    if "contact" in t or "مخاطب" in fa:
        return emit("contacts")

    # ── screenshot (via Shizuku bridge when available) ────
    if "screenshot" in t or "اسکرین" in fa or "صفحه را بگیر" in fa:
        return emit("screenshot")

    return 0  # no rule matched → caller uses the AI CLI


if __name__ == "__main__":
    sys.exit(main())
