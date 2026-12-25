#!/usr/bin/env python3
"""
Kiya Pro · web dashboard

Read-only status page. Standard library only (no pip install needed).

    python3 web/app.py            # uses AK_WEB_HOST/AK_WEB_PORT env
    AK_WEB_PORT=9000 python3 web/app.py

Endpoints:
    GET /          dashboard (single-file HTML, works offline)
    GET /api/status  JSON status snapshot
    GET /healthz   "ok"

Security model: this server only *reads* a few well-known paths and
reports presence flags. It never executes shell commands from requests,
and binds to 127.0.0.1 by default. Do not expose it to a LAN/WAN.
"""
import json
import os
import platform
import shutil
import socket
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HOST = os.environ.get("AK_WEB_HOST", "127.0.0.1")
try:
    PORT = int(os.environ.get("AK_WEB_PORT", "8765"))
except ValueError:
    PORT = 8765
APP_DIR = Path(os.environ.get("AK_DIR", str(Path.home() / ".termux-avid-kiya")))
DISTRO = os.environ.get("AK_UBUNTU_DISTRO", "ubuntu")


def ubuntu_rootfs() -> Path | None:
    candidates = []
    prefix = os.environ.get("PREFIX") or os.environ.get("AK_PREFIX")
    if prefix:
        candidates.append(Path(prefix))
    candidates.append(Path.home() / ".termux-prefix")
    candidates.append(Path.home().parent / "usr")  # Termux: $HOME/../usr == $PREFIX
    for base in candidates:
        # proot-distro >= 5: containers/<name>/rootfs; older: installed-rootfs/<name>
        for rootfs in (
            base / "var/lib/proot-distro/containers" / DISTRO / "rootfs",
            base / "var/lib/proot-distro/installed-rootfs" / DISTRO,
        ):
            if rootfs.is_dir() and ((rootfs / "bin/bash").exists() or (rootfs / "usr").is_dir()):
                return rootfs
    return None


def status_data() -> dict:
    rootfs = ubuntu_rootfs()
    bashrc = Path.home() / ".bashrc"
    bashrc_text = bashrc.read_text(errors="ignore") if bashrc.exists() else ""
    ai_candidates = {
        "mimo": ["root/.mimocode/bin/mimo", "usr/local/bin/mimo", "usr/bin/mimo"],
        "opencode": ["root/.opencode/bin/opencode", "usr/local/bin/opencode", "usr/bin/opencode"],
        "claude": ["usr/local/bin/claude", "usr/bin/claude", "root/.local/bin/claude"],
        "codex": ["usr/local/bin/codex", "usr/bin/codex", "root/.local/bin/codex"],
        "gemini": ["usr/local/bin/gemini", "usr/bin/gemini", "root/.local/bin/gemini"],
        "aider": ["root/.local/bin/aider", "usr/local/bin/aider", "usr/bin/aider"],
        "qwen": ["usr/local/bin/qwen", "usr/bin/qwen", "root/.local/bin/qwen"],
        "copilot": ["usr/local/bin/copilot", "usr/bin/copilot", "root/.local/bin/copilot"],
    }
    ai_tools = {name: bool(rootfs and any((rootfs / rel).exists() for rel in rels))
                for name, rels in ai_candidates.items()}
    mimo = ai_tools["mimo"]
    tools = {name: bool(shutil.which(name)) for name in
             ("pkg", "proot-distro", "curl", "git", "python3", "fish", "node")}
    return {
        "app": "Kiya Pro",
        "time": datetime.now(timezone.utc).isoformat(),
        "hostname": socket.gethostname(),
        "platform": platform.platform(),
        "python": platform.python_version(),
        "app_dir": str(APP_DIR),
        "checks": {
            "config_exists": (APP_DIR / "config").exists(),
            "bashrc_launcher_block": "AVID_KIYA_LAUNCHER" in bashrc_text,
            "api_provider_file": (APP_DIR / "web/provider.py").exists(),
            "ubuntu_installed": rootfs is not None,
            "ubuntu_rootfs": str(rootfs) if rootfs else None,
            "mimo_found": mimo,
            "ai_tools": ai_tools,
        },
        "termux_tools": tools,
    }


INDEX_HTML = """<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Kiya Pro Dashboard</title>
<style>
:root{color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;background:#0b0e1a;color:#e5e9f5}
header{padding:2.2rem 1.2rem 1.2rem;text-align:center}
h1{margin:0;font-size:1.9rem;background:linear-gradient(90deg,#7c3aed,#06b6d4);
-webkit-background-clip:text;background-clip:text;color:transparent}
.sub{color:#8b93b8;margin-top:.4rem}
.grid{max-width:900px;margin:0 auto;padding:1rem;display:grid;gap:1rem;
grid-template-columns:repeat(auto-fit,minmax(240px,1fr))}
.card{background:#131830;border:1px solid #232a4d;border-radius:14px;padding:1.1rem 1.2rem}
.card h2{margin:.1rem 0 .8rem;font-size:1.02rem;color:#aeb6d8}
.row{display:flex;justify-content:space-between;padding:.34rem 0;border-bottom:1px dashed #232a4d}
.row:last-child{border-bottom:0}
.ok{color:#34d399;font-weight:650}.no{color:#64748b}.mono{font-family:ui-monospace,monospace;font-size:.85em;word-break:break-all}
footer{text-align:center;color:#5b6488;padding:1.4rem;font-size:.85rem}
button{background:linear-gradient(90deg,#7c3aed,#06b6d4);color:#fff;border:0;border-radius:9px;
padding:.5rem 1rem;cursor:pointer;font-weight:650}
</style></head><body>
<header><h1>KIYA PRO</h1><div class="sub">Termux · Ubuntu — local dashboard (read-only)</div></header>
<main class="grid" id="cards"><div class="card">Loading status…</div></main>
<div style="text-align:center;padding-bottom:1rem"><button onclick="load()">↻ Refresh</button></div>
<footer>Binds to localhost by default. It executes nothing — status only.<br>Auto-refreshes every 10s.</footer>
<script>
const pill=v=>v?'<span class="ok">● installed</span>':'<span class="no">○ not found</span>';
function row(k,v){return `<div class="row"><span>${k}</span><span>${v}</span></div>`}
async function load(){
  try{
    const d=await (await fetch('/api/status')).json();
    const c=d.checks,t=d.termux_tools;
    document.getElementById('cards').innerHTML=`
    <section class="card"><h2>System</h2>
      ${row('Host',d.hostname)}${row('Platform',`<span class="mono">${d.platform}</span>`)}
      ${row('Python',d.python)}${row('Time (UTC)',d.time.replace('T',' ').slice(0,19))}
      ${row('App dir',`<span class="mono">${d.app_dir}</span>`)}
    </section>
    <section class="card"><h2>Dashboard</h2>
      ${row('Config file',pill(c.config_exists))}
      ${row('~/.bashrc block',pill(c.bashrc_launcher_block))}
      ${row('AI API provider',pill(c.api_provider_file))}
      ${row('Ubuntu container',pill(c.ubuntu_installed))}
      ${row('MiMo (in Ubuntu)',pill(c.mimo_found))}
    </section>
    <section class="card"><h2>AI CLI · Ubuntu</h2>
      ${Object.entries(c.ai_tools||{}).map(([k,v])=>row(k,pill(v))).join('')}
    </section>
    <section class="card"><h2>Termux tools</h2>
      ${Object.entries(t).map(([k,v])=>row(k,pill(v))).join('')}
    </section>`;
  }catch(e){
    document.getElementById('cards').innerHTML='<section class="card">⚠ Could not load /api/status</section>';
  }
}
load(); setInterval(load,10000);
</script></body></html>"""


class Handler(BaseHTTPRequestHandler):
    server_version = "AvidDashboard/4.4.3"

    def _send(self, code: int, body: bytes, ctype: str) -> None:
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:  # noqa: N802 (stdlib API name)
        if self.path in ("/", "/index.html"):
            self._send(200, INDEX_HTML.encode(), "text/html; charset=utf-8")
        elif self.path == "/api/status":
            self._send(200, json.dumps(status_data(), indent=2).encode(), "application/json")
        elif self.path == "/healthz":
            self._send(200, b"ok", "text/plain; charset=utf-8")
        else:
            self._send(404, b'{"error":"not found"}', "application/json")

    def log_message(self, fmt: str, *args) -> None:  # keep console quiet-ish
        print(f"[web] {self.address_string()} - {fmt % args}")


def main() -> None:
    server = ThreadingHTTPServer((HOST, PORT), Handler)
    print(f"Avid dashboard → http://{HOST}:{PORT}  (Ctrl+C to stop)")
    if HOST not in ("127.0.0.1", "localhost", "::1"):
        print("⚠ AK_WEB_HOST is not localhost — this dashboard is read-only, "
              "but exposing it on a network is not recommended.")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopped.")


if __name__ == "__main__":
    main()
