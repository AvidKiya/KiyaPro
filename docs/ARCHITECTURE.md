# Architecture — Kiya Pro

```
┌────────────────────────────── Termux (Android) ──────────────────────────────┐
│                                                                              │
│  ~/.bashrc ──(marked block)──▶ scripts/launcher.sh ── loads ──▶ lib/*.sh     │
│                                   │ startup menu (arrow/numbered)            │
│                                   ├─▶ fish (child)                           │
│                                   ├─▶ lib/ubuntu.sh ──▶ proot-distro ────────┼──▶ Ubuntu rootfs
│                                   └─▶ bin/avid (hub)                         │     /root/.avid-launcher/
│                                                                              │       ├─ ubuntu-patch.sh
│  ~/.termux-avid-kiya/                lib/ubuntu.sh copies scripts/*.sh ──────┘       └─ ubuntu-packs.sh
│    ├─ config                         into the rootfs before running them
│    ├─ lib/  scripts/  bin/  web/
│    └─ logs/  backups/
└──────────────────────────────────────────────────────────────────────────────┘
```

## Modules

| File | Role |
|---|---|
| `install.sh` | Standalone, flag-driven installer. Backups, idempotent `~/.bashrc` block insert, config preservation, fish hook, `avid` symlink. `--dry-run` supported. |
| `uninstall.sh` | Removes only our marked blocks/symlink. App-dir and Ubuntu removal are explicit opt-ins. |
| `update.sh` | `git pull --ff-only` + re-run installer (from a checkout). |
| `scripts/launcher.sh` | Sourced from `~/.bashrc`. Guards: interactive-only, once-per-session, `AK_NO_LAUNCHER`, `AK_STARTUP_MENU`. Renders banner/info, optional countdown, then the menu. Sessions run as **child processes**. |
| `bin/avid` | Management hub: interactive menus + scriptable one-shots (`avid health`, `avid ubuntu info`, …). |
| `lib/config.sh` | Defaults → user config → boolean normalisation/validation. Single source of truth for settings. |
| `lib/ui.sh` | Colours (respects `NO_COLOR`/`TERM=dumb`/non-TTY), responsive centred banner, unicode-aware padding/truncation, spinner, arrow-key selector with numbered fallback. |
| `lib/utils.sh` | Logging, timestamped backups, boolean helpers, countdown reader. |
| `lib/voice.sh` + `scripts/stt_transcribe.py` | Voice pipeline: mic capture (Termux:API/sox), Android recognizer when present else offline Vosk/faster-whisper *inside* Ubuntu (prompt/audio via rootfs files), TTS replies via Termux:API. `ak_phone_agent_once()` is shared by typed and voice loops. |
| `lib/phone.sh` | Termux:API phone control (status/toast/notify/camera/location/clipboard/…) and the natural-language phone agent: the Ubuntu AI proposes ONE allowlisted JSON action, Termux shows it, a human confirms, then it executes. Sensitive actions re-confirm; non-interactive runs need `AK_PHONE_CONFIRM=1`. |
| `lib/logos.sh` | Android/Termux + Ubuntu artwork and panels (per-logo gradients), dual-logo startup screen, and per-environment splash screens (logo + specs). Preview via `avid logos` / `avid splash`. |
| `lib/system.sh` | Android/Termux info (getprop, `/proc/meminfo`, battery via `termux-battery-status`), optional wttr.in weather. |
| `lib/ubuntu.sh` | `proot-distro` wrapper. Installed-check is filesystem-based and resolves both proot-distro layouts: ≥5 `containers/<distro>/rootfs`, older `installed-rootfs/<distro>`. Helper scripts are **copied into** `/root/.avid-launcher/` before execution. |
| `lib/doctor.sh` | Fast health checks (commands, files, Ubuntu/MiMo presence, disk). |
| `scripts/ubuntu-patch.sh` | Runs **inside** Ubuntu: base tools, PATH fix, Node ≥ 20, fish/OMF, optional AI tools, verification table. Standalone by design (no Termux libs inside the container). |
| `scripts/ubuntu-packs.sh` | Runs **inside** Ubuntu: dev/security tool packs by name, plus a tools health listing. |
| `web/provider.py` | CLI→API provider server (`avid api`, stdlib only): OpenAI-compatible `/v1/models` + `/v1/chat/completions`, routing to headless CLIs inside Ubuntu (prompts via files in the rootfs, never shell-injected) or direct OpenAI-compatible upstreams from `ai.env` (`api:<model>`). Optional bearer token. |
| `web/app.py` | Read-only dashboard. Python stdlib `http.server` only. No request ever executes a command. |
| `tests/run_tests.sh` | Throwaway-HOME test suite with mocked `pkg`/`proot-distro`/`getprop`: syntax, ShellCheck (if present), install/idempotency/config-preservation, launcher guards, numbered menu, hub commands, web endpoints, uninstall. |

## Key design decisions

1. **Never rewrite the user's `~/.bashrc`.** The installer inserts a delimited
   block (`# >>> AVID_KIYA_LAUNCHER >>>` … `# <<< … <<<`), refreshing it in
   place on re-install, always after a timestamped backup. Uninstall removes
   exactly that block.
2. **Sessions are children, not `exec`.** Exiting fish/Ubuntu returns to the
   normal Termux shell instead of killing the session (the original used
   `exec fish`).
3. **Scripts-in-container instead of inline strings.** The original embedded
   huge nested `bash -lc '…'` strings — fragile quoting. Here, `lib/ubuntu.sh`
   copies `scripts/*.sh` into the rootfs and runs them by path.
4. **No slow probes.** “Is Ubuntu installed?” and “Is MiMo present?” are
   filesystem checks. The original ran a full `proot-distro login` per check.
5. **Config is sacred.** Re-installs keep the user's config (backed up);
   overwrite requires `--force-config`.
6. **Least-dependency UI.** Native true-colour gradient (no Ruby/lolcat
   needed), `NO_COLOR` support, plain-text fallbacks for pipes/CI.
7. **Web dashboard is read-only and stdlib-only.** Binds to localhost by
   default; it cannot run commands, so there is nothing to authenticate.

## Security notes

- Destructive actions (reinstall/remove Ubuntu, security packs) require typed
  confirmations (`REINSTALL`, `REMOVE`, `AUTHORIZED`).
- Config is created with mode `600` (it may grow secrets later).
- `uninstall.sh` refuses to `rm -rf` surprising paths (`/`, `$HOME`, …).
- Security packs are gated behind an explicit authorisation prompt and are
  intended for owned systems / CTF / lab / authorised targets only.
8. **Logos first.** `lib/logos.sh` renders the Android/Termux robot and the
   Ubuntu Circle of Friends as bitmap panels with per-logo gradients
   (side-by-side ≥74 cols, stacked below). The startup screen is
   logos → status strip → menu; selecting an environment prints that
   environment's splash (its logo + its specs) before entering the shell.
   Splashes can be disabled with `AK_SHOW_SPLASH=0`.
9. **Neofetch rendering.** `lib/logos.sh` renders fetch blocks
   (logo left, spec lines right, colour-palette footer) with per-system
   gradients. The startup screen is responsive: dual fetch blocks ≥106
   cols, compact dual logos with specs underneath ≥62 cols, stacked
   fetch blocks on narrow phones. Splashes are full fetch screens.
10. **Voice resolves to the same gated agent.** Speech is just another
    input modality for `ak_phone_agent_once()`: the transcript is shown,
    the proposed JSON action is confirmed by a human, sensitive actions
    re-confirm, and results are spoken back. No voice command ever maps
    to arbitrary shell execution.
