#!/usr/bin/env python3
"""
Kiya Pro — offline speech-to-text, runs INSIDE Ubuntu.

Usage: stt_transcribe.py <audio-file> [fa|en|auto]

Engines, in order:
  1. Vosk with a local model (best for Persian, tiny footprint):
       /root/.avid-launcher/vosk-model-fa        (fa)
       /root/.avid-launcher/vosk-model-en-us     (en)
       /root/.avid-launcher/vosk-model           (any)
     Install with: avid voice install   (from Termux)
  2. faster-whisper (WhisperModel, default "tiny"; env WHISPER_MODEL)

Output: transcript only on stdout. Progress/errors go to stderr.
Exit codes: 0 ok · 2 bad args/input · 3 no engine available.
"""
import json
import os
import subprocess
import sys
import wave
from pathlib import Path

BASE = Path("/root/.avid-launcher")


def eprint(*a):
    print(*a, file=sys.stderr)


def ensure_wav16k(src: Path) -> Path:
    """Return a 16kHz mono PCM WAV; convert with ffmpeg when needed."""
    try:
        with wave.open(str(src), "rb") as w:
            if w.getframerate() == 16000 and w.getnchannels() == 1 and w.getsampwidth() == 2:
                return src
    except Exception:
        pass
    out = BASE / "voice-16k.wav"
    r = subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", str(src),
         "-ar", "16000", "-ac", "1", "-f", "wav", str(out)],
        capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(f"ffmpeg convert failed: {r.stderr[-300:]}")
    return out


def try_vosk(audio: Path, lang: str) -> str | None:
    try:
        from vosk import KaldiRecognizer, Model, SetLogLevel
    except Exception:
        return None
    SetLogLevel(-1)
    candidates = []
    env_model = os.environ.get("VOSK_MODEL")
    if env_model:
        candidates.append(Path(env_model))
    if lang in ("fa", "auto"):
        candidates.append(BASE / "vosk-model-fa")
    if lang in ("en", "auto"):
        candidates.append(BASE / "vosk-model-en-us")
    candidates.append(BASE / "vosk-model")
    model_dir = next((c for c in candidates if c.is_dir()), None)
    if model_dir is None:
        return None
    wav_path = ensure_wav16k(audio)
    model = Model(str(model_dir))
    rec = KaldiRecognizer(model, 16000)
    texts = []
    with wave.open(str(wav_path), "rb") as wf:
        while True:
            data = wf.readframes(4000)
            if not data:
                break
            if rec.AcceptWaveform(data):
                t = json.loads(rec.Result()).get("text", "").strip()
                if t:
                    texts.append(t)
    t = json.loads(rec.FinalResult()).get("text", "").strip()
    if t:
        texts.append(t)
    return " ".join(texts).strip() or None


def try_whisper(audio: Path, lang: str) -> str | None:
    try:
        from faster_whisper import WhisperModel
    except Exception:
        return None
    size = os.environ.get("WHISPER_MODEL", "tiny")
    eprint(f"[stt] faster-whisper model={size} …")
    model = WhisperModel(size, device="cpu", compute_type="int8")
    segments, _info = model.transcribe(
        str(audio), language=None if lang == "auto" else lang, beam_size=1)
    return " ".join(s.text.strip() for s in segments).strip() or None


def main() -> int:
    if len(sys.argv) < 2:
        eprint("usage: stt_transcribe.py <audio> [fa|en|auto]")
        return 2
    audio = Path(sys.argv[1])
    lang = sys.argv[2] if len(sys.argv) > 2 else "auto"
    if not audio.exists():
        eprint(f"audio file not found: {audio}")
        return 2
    for engine in (try_vosk, try_whisper):
        try:
            text = engine(audio, lang)
        except Exception as exc:  # keep trying the next engine
            eprint(f"[stt] {engine.__name__} failed: {exc}")
            text = None
        if text:
            print(text)
            return 0
    eprint("No STT engine available. Install it with: avid voice install")
    return 3


if __name__ == "__main__":
    raise SystemExit(main())
