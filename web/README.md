# Web dashboard — `avid web`

Local, **read-only** status page. Python 3 standard library only — no `pip install`, no Flask.

```bash
avid web
# → http://127.0.0.1:8765
```

| Endpoint | Description |
|---|---|
| `GET /` | Dashboard UI (single-file HTML, works offline, auto-refresh) |
| `GET /api/status` | JSON snapshot: system, config/bashrc-block presence, Ubuntu + MiMo detection, Termux tools |
| `GET /healthz` | `ok` |

Configure in `~/.termux-avid-kiya/config`:

```bash
AK_WEB_HOST="127.0.0.1"   # keep localhost (recommended)
AK_WEB_PORT="8765"
```

**Security:** the server never executes commands from requests — it only checks
well-known paths and reports presence flags. Still, do not bind it to a public
interface. (The original project referenced a `web/` folder that didn't exist
in the repo, which broke its installer; this implementation is self-contained.)
