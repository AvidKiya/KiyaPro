#!/usr/bin/env python3
"""
Kiya Pro · AI provider server

Turns the AI CLIs installed inside Ubuntu (Claude Code, OpenCode, Codex,
Gemini, MiMo, Aider, Qwen, Copilot) into an **OpenAI-compatible HTTP API**,
so your phone acts like an AI provider endpoint:

    GET  /healthz                -> ok
    GET  /v1/models              -> models = available CLIs (+ direct-API models)
    POST /v1/chat/completions    -> routes by "model" to a CLI or direct API

Examples:
    curl http://127.0.0.1:8766/v1/models
    curl http://127.0.0.1:8766/v1/chat/completions -H 'Content-Type: application/json' \\
      -d '{"model":"opencode","messages":[{"role":"user","content":"say hi"}]}'
    curl ... -d '{"model":"claude","messages":[...]}'           # Claude Code headless
    curl ... -d '{"model":"api:gpt-4o-mini","messages":[...]}'  # direct OpenAI-compatible API (ai.env)

Env (from config / ai.env):
    AK_API_HOST=127.0.0.1  AK_API_PORT=8766  AK_API_TOKEN=...  AK_API_TIMEOUT=300
    AK_UBUNTU_DISTRO=ubuntu
    OPENAI_API_KEY / OPENAI_BASE_URL / AK_AI_MODELS   (from ~/.termux-avid-kiya/ai.env)
"""
import hmac
import json
import os
import shlex
import subprocess
import time
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib import error as urlerror
from urllib import request as urlrequest

HOST = os.environ.get("AK_WEB_HOST", os.environ.get("AK_API_HOST", "127.0.0.1"))
# AK_API_HOST takes precedence when set by the hub
HOST = os.environ.get("AK_API_HOST", HOST)
try:
    PORT = int(os.environ.get("AK_API_PORT", "8766"))
except ValueError:
    PORT = 8766
TOKEN = os.environ.get("AK_API_TOKEN", "")
try:
    TIMEOUT = int(os.environ.get("AK_API_TIMEOUT", "300"))
except ValueError:
    TIMEOUT = 300
DISTRO = os.environ.get("AK_UBUNTU_DISTRO", "ubuntu")
APP_DIR = Path(os.environ.get("AK_DIR", str(Path.home() / ".termux-avid-kiya")))
PROMPT_NAME = "prompt-api.txt"


def load_ai_env() -> dict:
    """User keys from ~/.termux-avid-kiya/ai.env (KEY=value lines)."""
    data = {}
    f = APP_DIR / "ai.env"
    if f.exists():
        for raw in f.read_text(errors="ignore").splitlines():
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("export "):
                line = line[len("export "):].lstrip()
            if "=" in line:
                k, v = line.split("=", 1)
                data[k.strip()] = v.strip().strip('"').strip("'")
    return data


AI_ENV = load_ai_env()
for k, v in AI_ENV.items():
    os.environ.setdefault(k, v)


def ubuntu_rootfs() -> Path | None:
    candidates = []
    prefix = os.environ.get("PREFIX") or os.environ.get("AK_PREFIX")
    if prefix:
        candidates.append(Path(prefix))
    candidates.append(Path.home() / ".termux-prefix")
    candidates.append(Path.home().parent / "usr")
    for base in candidates:
        # proot-distro >= 5: containers/<name>/rootfs; older: installed-rootfs/<name>
        for rootfs in (
            base / "var/lib/proot-distro/containers" / DISTRO / "rootfs",
            base / "var/lib/proot-distro/installed-rootfs" / DISTRO,
        ):
            if rootfs.is_dir() and ((rootfs / "bin/bash").exists() or (rootfs / "usr").is_dir()):
                return rootfs
    return None


# tool -> (label, rootfs candidates, headless template, supports --model)
TOOLS = {
    "mimo": ("MiMo Code",
             ["root/.mimocode/bin/mimo", "usr/local/bin/mimo", "usr/bin/mimo"],
             'mimo run "{PROMPT}"', False),
    "opencode": ("OpenCode",
                 ["root/.opencode/bin/opencode", "usr/local/bin/opencode", "usr/bin/opencode"],
                 'opencode run {MODEL}"{PROMPT}"', True),
    "claude": ("Claude Code",
               ["usr/local/bin/claude", "usr/bin/claude", "root/.local/bin/claude"],
               'claude -p "{PROMPT}" {MODEL}', True),
    "codex": ("Codex (OpenAI GPT)",
              ["usr/local/bin/codex", "usr/bin/codex", "root/.local/bin/codex"],
              'codex exec {MODEL}"{PROMPT}"', True),
    "gemini": ("Gemini CLI",
               ["usr/local/bin/gemini", "usr/bin/gemini", "root/.local/bin/gemini"],
               'gemini {MODEL}-p "{PROMPT}"', True),
    "aider": ("Aider",
              ["root/.local/bin/aider", "usr/local/bin/aider", "usr/bin/aider"],
              'aider --message "{PROMPT}" --no-auto-commits {MODEL}', True),
    "qwen": ("Qwen Code",
             ["usr/local/bin/qwen", "usr/bin/qwen", "root/.local/bin/qwen"],
             'qwen {MODEL}-p "{PROMPT}"', True),
    "copilot": ("GitHub Copilot CLI",
                ["usr/local/bin/copilot", "usr/bin/copilot", "root/.local/bin/copilot"],
                'copilot -p "{PROMPT}" {MODEL}', True),
}


def available_tools() -> dict:
    rootfs = ubuntu_rootfs()
    out = {}
    if not rootfs:
        return out
    for name, (_label, cands, _tpl, _sm) in TOOLS.items():
        if any((rootfs / rel).exists() for rel in cands):
            out[name] = True
    return out


def direct_configured() -> bool:
    return bool(os.environ.get("OPENAI_API_KEY"))


def direct_model_ids() -> list:
    raw = os.environ.get("AK_AI_MODELS", "")
    models = [m.strip() for m in raw.split(",") if m.strip()]
    return models or ["gpt-4o-mini"]


def flatten_messages(messages) -> str:
    parts = []
    for msg in messages or []:
        if not isinstance(msg, dict):
            continue
        content = msg.get("content", "")
        if isinstance(content, list):  # OpenAI vision-style parts
            content = " ".join(
                str(p.get("text", "")) for p in content if isinstance(p, dict))
        content = str(content).strip()
        if not content:
            continue
        role = str(msg.get("role", "user"))
        parts.append(f"{role}: {content}" if role != "user" or len(messages) > 1 else content)
    return "\n\n".join(parts).strip()


def run_cli(tool: str, prompt: str, model: str | None) -> str:
    rootfs = ubuntu_rootfs()
    if rootfs is None:
        raise RuntimeError("Ubuntu rootfs not found on this device")
    _label, _cands, template, supports_model = TOOLS[tool]
    prompt_host = rootfs / "root/.avid-launcher" / PROMPT_NAME
    prompt_host.parent.mkdir(parents=True, exist_ok=True)
    prompt_host.write_text(prompt)
    inside_prompt = f"/root/.avid-launcher/{PROMPT_NAME}"

    model_flag = ""
    if model and supports_model:
        flag = {"opencode": "--model ", "codex": "--model ", "gemini": "--model ",
                "qwen": "--model ", "claude": "--model ", "aider": "--model ",
                "copilot": "--model "}.get(tool, "")
        model_flag = flag + shlex.quote(model) + " " if flag else ""

    cmd_body = template.replace("{PROMPT}", f"$(cat {inside_prompt})").replace("{MODEL}", model_flag)
    full = ("export PATH=/root/.mimocode/bin:/root/.opencode/bin:/usr/local/bin:$PATH; "
            + cmd_body)
    try:
        proc = subprocess.run(
            ["proot-distro", "login", DISTRO, "--", "bash", "-lc", full],
            capture_output=True, text=True, timeout=TIMEOUT)
    except subprocess.TimeoutExpired:
        raise TimeoutError(f"{tool} timed out after {TIMEOUT}s")
    out = (proc.stdout or "").strip()
    if proc.returncode != 0:
        tail = (proc.stderr or out)[-600:]
        raise RuntimeError(f"{tool} failed (rc={proc.returncode}): {tail}")
    return out


def run_direct(model: str, messages) -> tuple[str, str]:
    base = os.environ.get("OPENAI_BASE_URL", "https://api.openai.com/v1").rstrip("/")
    key = os.environ.get("OPENAI_API_KEY", "")
    if not key:
        raise RuntimeError("Direct API needs OPENAI_API_KEY in ai.env (avid ai providers)")
    payload = {"model": model, "messages": messages, "stream": False}
    req = urlrequest.Request(
        f"{base}/chat/completions", data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json", "Authorization": f"Bearer {key}"},
        method="POST")
    try:
        with urlrequest.urlopen(req, timeout=120) as resp:
            data = json.loads(resp.read().decode())
    except urlerror.HTTPError as e:
        raise RuntimeError(f"upstream API HTTP {e.code}: {e.read().decode(errors='ignore')[:400]}")
    choice = (data.get("choices") or [{}])[0]
    content = ((choice.get("message") or {}).get("content") or "").strip()
    return content, data.get("model", model)


class ApiError(Exception):
    def __init__(self, status: int, message: str):
        super().__init__(message)
        self.status = status
        self.message = message


class Handler(BaseHTTPRequestHandler):
    server_version = "AvidProvider/4.4.4"

    # -- helpers -------------------------------------------------
    def _json(self, code: int, obj: dict) -> None:
        body = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(body)

    def _error(self, code: int, message: str) -> None:
        self._json(code, {"error": {"message": message, "type": "avid_provider_error"}})

    def _authed(self) -> bool:
        if not TOKEN:
            return True
        return hmac.compare_digest(self.headers.get("Authorization", ""), f"Bearer {TOKEN}")

    # -- routes --------------------------------------------------
    def do_GET(self) -> None:  # noqa: N802
        if self.path in ("/healthz", "/v1/health"):
            self._json(200, {"status": "ok", "app": "avid-provider"})
        elif self.path == "/v1/models":
            if not self._authed():
                self._error(401, "bad or missing API token"); return
            data = []
            for name, ok in available_tools().items():
                if ok:
                    data.append({"id": name, "object": "model", "owned_by": "avid-phone",
                                 "label": TOOLS[name][0]})
            if direct_configured():
                for mid in direct_model_ids():
                    data.append({"id": f"api:{mid}", "object": "model",
                                 "owned_by": "direct-api", "label": f"Direct API: {mid}"})
            self._json(200, {"object": "list", "data": data})
        elif self.path in ("/", "/v1"):
            self._json(200, {"app": "Avid AI Provider (phone)",
                             "usage": "POST /v1/chat/completions {model, messages}",
                             "models": "GET /v1/models"})
        else:
            self._error(404, "not found")

    def do_POST(self) -> None:  # noqa: N802
        if self.path != "/v1/chat/completions":
            self._error(404, "not found"); return
        if not self._authed():
            self._error(401, "bad or missing API token"); return
        try:
            length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            length = 0
        if length <= 0 or length > 1_000_000:
            self._error(400, "invalid Content-Length"); return
        try:
            payload = json.loads(self.rfile.read(length).decode())
        except Exception:
            self._error(400, "invalid JSON body"); return

        messages = payload.get("messages") or []
        model_req = str(payload.get("model") or "")
        stream = bool(payload.get("stream"))
        prompt = flatten_messages(messages)
        if not prompt:
            self._error(400, "messages must contain text"); return

        try:
            if model_req.startswith("api:") or (model_req and model_req.split("/")[0] not in TOOLS and direct_configured()):
                content, used_model = run_direct(model_req.removeprefix("api:"), messages)
                tool_label = "direct-api"
            else:
                tool = model_req.split("/")[0] if model_req else ""
                submodel = model_req.split("/", 1)[1] if "/" in model_req else None
                avail = available_tools()
                if tool not in TOOLS:
                    tool = next((t for t in ("opencode", "claude", "codex", "gemini", "mimo")
                                 if t in avail), "")
                    submodel = None
                if not tool:
                    raise ApiError(503, "no AI CLI available — install one: avid ai opencode")
                if tool not in avail:
                    raise ApiError(503, f"{tool} is not installed in Ubuntu — run: avid ai {tool}")
                content = run_cli(tool, prompt, submodel)
                used_model = model_req or tool
                tool_label = tool
        except ApiError as e:
            self._error(e.status, e.message); return
        except TimeoutError as e:
            self._error(504, str(e)); return
        except RuntimeError as e:
            self._error(502, str(e)); return

        resp_obj = {
            "id": "chatcmpl-" + uuid.uuid4().hex[:16],
            "object": "chat.completion",
            "created": int(time.time()),
            "model": used_model,
            "provider": tool_label,
            "choices": [{"index": 0, "message": {"role": "assistant", "content": content},
                         "finish_reason": "stop"}],
            "usage": {"prompt_tokens": 0, "completion_tokens": 0, "total_tokens": 0},
        }
        if stream:
            chunk = {"id": resp_obj["id"], "object": "chat.completion.chunk",
                     "created": resp_obj["created"], "model": used_model,
                     "choices": [{"index": 0, "delta": {"role": "assistant", "content": content},
                                  "finish_reason": None}]}
            body = (f"data: {json.dumps(chunk)}\n\n" "data: [DONE]\n\n").encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/event-stream")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        else:
            self._json(200, resp_obj)

    def log_message(self, fmt: str, *args) -> None:
        print(f"[provider] {self.address_string()} - {fmt % args}", flush=True)


def main() -> None:
    server = ThreadingHTTPServer((HOST, PORT), Handler)
    print(f"Avid AI Provider → http://{HOST}:{PORT}/v1  (Ctrl+C to stop)", flush=True)
    print(f"  tools available: {sorted(available_tools())}  direct-API: {direct_configured()}",
          flush=True)
    if HOST not in ("127.0.0.1", "localhost", "::1") and not TOKEN:
        print("Refusing to start: AK_API_HOST is not loopback and no AK_API_TOKEN is set. "
              "Set AK_API_TOKEN in config before exposing the provider.", flush=True)
        raise SystemExit(2)
    if not TOKEN:
        print("  ⚠ no AK_API_TOKEN set: any local app/process can call this API. "
              "Set AK_API_TOKEN in config unless every local app is trusted.", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopped.")


if __name__ == "__main__":
    main()
