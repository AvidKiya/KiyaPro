# Changelog

All notable changes to Kiya Kiya Termux Ubuntu Launcher PRO.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [4.4.11] — 2026-12-25

### Fixed
- **`kiya update` could delete its own `lib/` and die mid-install**
  (reproduced exactly from a real device): the updater copies
  the new tarball over the app dir and runs install.sh from
  inside it, so `PROJECT_DIR == APP_DIR`; `copy_path` then ran
  `rm -rf "$DST"` — deleting the source — and `cp` failed with
  `cannot stat '.../.termux-kiya/lib'`, leaving a broken install
  (config/ai.env/scripts/bin/Ubuntu untouched, only `lib/` gone).
  `copy_path` now detects SRC==DST (string or resolved path) and
  skips the copy — the files are already the new copies. The
  per-file copies in step 3 get the same same-file guard.
  Recovery for an affected install: re-run the one-command
  installer (fresh clone path) — config is preserved.

## [4.4.10] — 2026-12-25

### Fixed
- **Aider (and pipx tools) could report "done" while no binary
  existed:** a stale/half-finished pipx venv makes
  `pipx install` exit 0 with "already installed" (found on a
  real device after the 4.4.9 rename: `[✓] Aider (pipx) done`
  followed by `[ ] aider not installed` in verification, while
  Gemini/Qwen/Copilot installed fine). The patch and packs now
  verify the binary afterwards, clear the stale venv and
  force-reinstall before reporting.
- **npm self-update engine failure** on Node 22.22.1 (npm@latest
  needs ^22.22.2): falls back to npm@11; a remaining failure is
  labelled non-fatal (the installed npm still works).

### Added
- **Kiya opens by itself at Termux start.** The fish hook
  (`conf.d/kiya-launcher.fish`) now runs the hub once per
  session instead of exec-ing a bash whose launcher never
  showed (a manual trailing `fish` line in `~/.bashrc` used to
  bypass the startup menu entirely). For bash, set
  `AK_STARTUP_HUB="1"` in config to open the full hub instead
  of the classic menu. `AK_STARTUP_MENU=0` disables both.

## [4.4.9] — 2026-12-25

### Changed
- **The command is now `kiya` — everywhere.** `bin/avid` →
  `bin/kiya`, the PATH symlink, menus, docs, boot/widget hooks
  (`kiya-boot`, `KiyaVoiceAgent`, `KiyaPhoneStatus`), the Ubuntu
  state dir (`/root/.kiya`), profile hooks and markers all use
  the Kiya name. There is no `avid` command anymore. (The GitHub
  path `AvidKiya/KiyaPro` in URLs is the repository address and
  stays as-is.)
- **Automatic migration on install/update:** an existing
  `~/.termux-avid-kiya` install (config, ai.env, logs) is carried
  to `~/.termux-kiya`; old `.bashrc`/fish blocks, the old profile
  hook and the old `avid` symlink are replaced/removed; inside
  Ubuntu `/root/.avid-launcher` (Vosk models, prompt files,
  ai.env) is moved to `/root/.kiya`. Nothing is re-downloaded.
  Pre-rename `AVID_*` env names for install-remote.sh
  (`AVID_REPO`, `AVID_BRANCH`, `AVID_SRC`, `AVID_SETUP`) are
  still accepted as fallbacks.

## [4.4.8] — 2026-12-25

### Fixed
- **Vosk false "ready":** the voice pack verified only
  `import vosk` and printed "ready (fa + en models)" even when the
  English model download had failed (seen on a real device:
  `model download failed: .../vosk-model-en-us` followed by a
  green ready). Verification now also requires both model dirs
  (`conf/mfcc.conf`) and reports engine/fa/en separately.
- **English model could never land:** after unpacking, a broad
  `vosk-model-*` glob also matched the already-installed Persian
  model dir, so `mv` failed. The exact extracted dir of the model
  being fetched is now moved instead.
- **Model download fallback routes:** curl (with `--retry`) →
  retry → wget → http before giving up, each run_bounded-visible.
- **Security health check explains itself:** the trailing
  "Security tools present" list runs after every pack and is
  check-only; it now says so and prints `kiya cyber full` when
  tools are missing instead of looking like a failed install.
  `kiya voice status` likewise shows fa/en model presence.

## [4.4.7] — 2026-12-25

### Fixed
- **npm did not exist inside Ubuntu (found from a real device's
  verification table: `npm → not installed`, while `node` resolved
  to Termux's binary leaked through proot's PATH).** The patch
  checked Node ≥ 20 and stopped there; every npm-based AI installer
  (Gemini/Qwen/Copilot/Claude/Codex) then failed. This hit fresh
  installs too — nothing in the base apt list provided npm. The
  patch now ensures npm inside Ubuntu via apt (`apt_try nodejs npm`)
  whenever `have npm` fails, both after the Node check and again
  inside `ai_npm_install` before installing.
- **Fallback routes everywhere (nothing is silently skipped):**
  when a primary download/install fails, an automatic second route
  is tried before giving up — npm registry → npmmirror mirror;
  Aider/pipx tools → PyPI mirror (aliyun); Oh My Fish →
  `raw.githubusercontent.com` then the `github.com/.../raw/...`
  URL (the exact form that works on networks where only one host
  is reachable) on both Termux and Ubuntu sides; Vosk model
  downloads retry once; the NodeSource setup itself is now
  run_bounded-visible instead of silent. Failures after all routes
  still land in the patch verification table as `[ ] not
  installed`, and `kiya setup` remains resumable.
- Note: `mode=free` still intentionally skips the paid/subscription
  CLIs (MiMo, Claude Code, Codex). `kiya setup all` installs every
  AI CLI for a fully-loaded fresh device.

## [4.4.6] — 2026-12-25

### Changed
- **fish + Oh My Fish + batman theme: explicit confirmation.**
  Detection behaviour was already correct and is unchanged: the
  fish package is installed only if missing (pkg/apt check), the
  OMF framework only if `type -q omf` fails (a manual
  `curl -L …/oh-my-fish/bin/install | fish` install is detected
  and not re-downloaded), and the batman theme is always ensured
  (`omf install batman` + activation — a no-op when already
  present). What changed is visibility: both the Termux-side
  installer and the Ubuntu patch now print a clear
  `[✓] batman theme active` on success, or an actionable warning
  (`fish -c 'omf theme batman'`) if activation failed, instead of
  succeeding silently. This applies independently in Termux and
  inside Ubuntu (separate fish installs); menu options 1/2 land
  in fish with the batman prompt when it is active.

## [4.4.5] — 2026-12-25

### Fixed
- **Silent installs looked like hangs.** Even with timeouts, the
  bounded installs (AI CLIs via npm/pipx/curl, Aider, Vosk, theme)
  ran with output to `/dev/null`, so a multi-minute download was
  indistinguishable from a freeze (reported at the Aider step,
  right after OpenCode succeeded and the npm-based CLIs failed
  invisibly). All network installs in `ubuntu-patch.sh`,
  `ubuntu-packs.sh` and the Termux-side fish step now go through
  `run_bounded`: a live elapsed-time heartbeat (ticking seconds =
  downloading, not stuck), the same generous timeouts, and — on
  failure — the last lines of the real error output instead of
  silence (npm/pipx failures no longer hide their cause).
  Resuming is unchanged: Ctrl+C is safe, and re-running
  `kiya setup` (or the one-command installer) detects what is
  already installed and only runs what is missing.

## [4.4.4] — 2026-12-25

### Fixed
- **All remaining silent network installs in the Ubuntu patch are
  now time-bounded** (same hang class as 4.4.3, found by auditing
  every `>/dev/null` network call): AI CLI installers
  (`curl … | bash` for MiMo/OpenCode, `npm install -g` for
  Claude/Codex/Gemini/Qwen/Copilot and the fallbacks, pipx/pip for
  Aider), capability-pack pipx/npm/pip installs and the Vosk model
  downloads. Generous bounds (curl `--max-time` 120–600s, `timeout`
  300–600s, stdin `/dev/null`); on timeout the step warns and setup
  continues, and the final verification table shows exactly what
  is present. Re-running setup is fully resumable: Termux packages,
  the Ubuntu container, config, `ai.env`, bashrc/fish hooks and
  already-installed Ubuntu tools/pipx apps/Vosk models are detected
  and skipped (only quick version checks / updates run), while
  missing pieces — e.g. the AI and voice steps skipped after a
  Ctrl+C — are installed. The static hang-guard test now also
  covers the AI and voice-pack bounds.

## [4.4.3] — 2026-12-25

### Fixed
- **Setup could hang forever at the fish/OMF theme step.** The Oh My
  Fish installer, `omf install batman`, the npm self-update and the
  lolcat gem install all ran over the network with no timeout and
  with stdout sent to `/dev/null`, so a single stalled connection to
  GitHub made the whole Ubuntu patch look frozen on a blank screen
  (reported on a real device right after the 4.4.2 fix). All of
  these optional/cosmetic steps are now bounded (`timeout` 30–300s,
  curl `--connect-timeout 10 --max-time 30`, stdin from `/dev/null`)
  and skipped with a warning on timeout — the patch always continues
  to the AI tools. A visible "fish theme step done" line replaces
  the silent blank. Regression-checked by a static test guard.
- If you Ctrl+C'd out of a hung 4.4.2 setup: nothing is damaged.
  Update (`kiya update` or the one-command installer) and re-run
  `kiya setup` — finished steps are detected and skipped, the rest
  (patch remainder, AI CLIs, voice pack) completes.

## [4.4.2] — 2026-12-25

### Fixed
- **proot-distro ≥ 5 rootfs layout.** Newer proot-distro (5.x, incl.
  5.12 from Termux packages) stores containers at
  `containers/<name>/rootfs` instead of `installed-rootfs/<name>`.
  Kiya Pro only looked at the legacy path, so right after a successful
  `proot-distro install` every follow-up step (Ubuntu patch, AI CLIs,
  capability tools, voice pack) wrongly reported "Ubuntu is not
  installed yet". `ak_ubuntu_rootfs` (and the web dashboard/provider
  rootfs finders) now resolve both layouts, modern preferred.
  `ak_ubuntu_install` also re-verifies detection after install and
  fails loudly with the searched path instead of a false success.
- **Release asset automation.** `.github/workflows/release.yml` now
  also triggers on `v*` tag pushes and creates the Release (with
  generated notes) when missing, so publishing a release is:
  bump version → merge → push tag `vX.Y.Z`.
- README accuracy: real clone URL, test count 68, default
  `AK_UI_LANG="fa"` (several of these were lost in a parallel-edit
  race during the 4.4.1 publish and are restored here).

### How to recover a 4.4.1 install that hit this bug
Ubuntu itself is fine — only the patch/AI/voice steps were skipped.
Update and re-run setup (Ubuntu is detected, not re-downloaded):
`kiya update` (or re-run the one-command installer), then `kiya setup`.

## [4.4.1] — 2026-12-25

### Changed
- Project repository is now **AvidKiya/KiyaPro** everywhere:
  one-command install, update-check URL (`AK_REPO_URL`), tarball
  fallback and all docs point at the new repo. Clone folder name
  is `KiyaPro` too (`KIYA_SRC=$HOME/KiyaPro`).

## [4.4.0] — 2026-12-25

### Changed / Added
- **Name: Kiya Pro.** The project is no longer called "Termux Ubuntu
  Launcher" anywhere in the UI/docs — it is simply **Kiya Pro**
  (the GitHub repo slug stays for URL compatibility).
- **Full Persian by default**: `AK_UI_LANG` defaults to `fa` (menus,
  banners, prompts, voice replies). Voice already defaults to
  Persian (`AK_VOICE_LANG=fa`, TTS `fa-IR`).
- **Persian display fix for Termux.** Termux cannot shape
  Arabic-script text, so Persian rendered reversed and disconnected.
  New `scripts/fa_reshape.py` converts display text to Unicode
  Presentation Forms-B in visual order (verified against the
  reference arabic-reshaper shaping); wired into banners, menus
  (`ak_select` title/options/hint), status lines and info/warn/err
  printers. Toggle: `AK_FA_RESHAPE=0`. For best glyphs, install a
  Persian font at `~/.termux/font.ttf` (see docs/COMPLETE_FA.md).

## [4.3.0] — 2026-12-25

### Added
- **Startup update check.** Every Termux open (throttled to
  `AK_UPDATE_INTERVAL_H`, default 24h) Kiya Pro checks the project
  repo for a newer release; if one exists it shows the versions and
  asks `y/N` before updating (`AK_UPDATE_AUTO=1` updates without
  asking). Works for git clones (fast-forward pull) and zip installs
  (fresh tarball; user config/`ai.env` preserved). Silent when
  offline. Manual: `kiya checkupdate` / `kiya update`.
- **🧰 ابزار های من (My Tools)** — a categorized menu of the Termux
  tools people actually use: programming (Python, Node, Git, gh,
  Neovim, Clang, Go, Rust, Tmux, HTTPie, jq), security & pentest
  (Nmap, SQLMap, Hydra, Nikto, Gobuster, Dirb, ffuf, John, Hashcat,
  Tcpdump, Masscan, WAFW00F, Metasploit), network & download
  (curl, wget, Aria2, yt-dlp, FFmpeg, OpenSSH, OpenSSL, iPerf3,
  Socat), Android (ADB/Fastboot, Scrcpy, Apktool, JADX, ApkKeep)
  and utilities (Htop, Ranger, Fzf, Bat, Eza, Neofetch, Figlet,
  ImageMagick, Nano). Tap = install (pkg/pip with fallbacks) & run;
  ✓ marks installed tools; per-category "install all" too.
  Reachable from the startup menu, the hub, `kiya mytools`, and by
  voice/typing «ابزارهای من».

## [4.2.1] — 2026-12-25

### Fixed (based on user feedback)
- **Classic menu is the startup screen again.** v4.2.0 put a separate
  assistant screen *before* the menu; that was wrong. Now the classic
  environment menu (and the Kiya Pro hub) opens exactly as before, and
  **Kiya is active inside those menus**: while any menu waits, say
  «Kiya» + your task, or press `t` and type it — phone actions, Ubuntu
  tasks and navigation all work without leaving the menu.
- Implementation: `ak_select` gained timed input windows with a Kiya
  scan hook (`ak_kiya_select_scan`); routing core extracted to
  `ak_kiya_task_core`; launcher loads phone/voice/audit engines for
  in-menu tasks. `kiya assistant` full-screen home still available;
  `AK_KIYA_ASSISTANT_HOME=0` restores silent classic menus.

## [4.2.0] — 2026-12-25

### Added / Changed
- **Rebrand: Kiya Pro.** Display name everywhere is now *Kiya Pro*
  (internal data dir `~/.termux-kiya` kept for upgrade compatibility).
- **Assistant-first startup**: every new Termux session (and every
  `kiya` hub open) lands on the Kiya assistant home — say **«Kiya»**
  (configurable wake word, also «کیا») then speak, or type any task.
  Phone actions, Ubuntu tasks and navigation («اوبونتو»، «منو»، «خروج»…)
  all route through one router (`ak_kiya_task`): phone agent first,
  Ubuntu workspace agent as automatic fallback.
- Keys on the assistant home: `Enter`/`T` type a task · `M` full menu ·
  `Q` exit back to plain Termux. Classic behaviour remains available
  with `AK_KIYA_ASSISTANT_HOME=0`.
- `kiya assistant` subcommand + "Talk to Kiya" hub menu item.
- Wake-word scans prefer the offline mic engine (no repeated Android
  recognizer popups); `ak_voice_listen` gained seconds/offline params.

## [4.1.1] — 2026-12-25

### Security hardening (from a full security review)
- Provider: **refuses to start on a non-loopback bind without
  `AK_API_TOKEN`** (previously warned only); token compared with
  `hmac.compare_digest`; startup warning when no token is set.
- Audit log + session memory: fields sanitised to a single line
  (no forged log entries via embedded newlines/tabs), files `chmod 600`.
- Voice: recordings are deleted after transcription (both the Termux
  copy and the copy inside Ubuntu).
- `install-remote.sh`: refuses unsafe `KIYA_SRC` values (`/`, `$HOME`, …)
  before any `rm -rf`.
- Shizuku: screenshots use a stamped filename on shared storage and are
  deleted from `/sdcard` right after copying; allowlist now also denies
  `..` paths and package install/delete intents.

## [4.1.0] — 2026-12-25

### Added
- **GitHub-ready**: `install-remote.sh` one-command install+setup from
  GitHub (`curl -fsSL …/install-remote.sh | bash`), `setup.sh`, and
  `install.sh --full` (auto-runs `kiya setup`). Publish guide in
  `docs/GITHUB_FA.md`; issue/PR templates + `SECURITY.md`; stronger CI
  (ShellCheck + syntax + tests).
- **Free-model catalog** (`lib/ai_catalog.sh`, `kiya ai free`): every AI
  picker/menu now badges cost — `[FREE★]` OpenCode built-in free models
  (no key), `[FREE*]` Copilot Free / Aider+OpenRouter :free / Gemini API
  free tier / Qwen via OpenRouter·Groq·local, `[PLAN]` MiMo Token Plan,
  `[PAID]` Claude/Codex (local `--oss`/Ollama routes noted).
- **Capability engine** (`lib/capabilities.sh`): the agent installs
  missing tools inside Ubuntu on demand (apt/pip/npm registry +
  generic `python:`/`npm:`/`apt:` packages), audit-logged.
- **Unified agent**: new `ubuntu_task` phone/voice action and
  `kiya agent [tool] "any task"` CLI — downloads, conversions, coding,
  research and file work run in Ubuntu and install what they need;
  the agent-mode prompt now mandates install-then-continue + verify.
- `kiya setup [free|all|none]` full auto-setup (Ubuntu + patch + AI
  set + capability tools + voice pack + automation) + hub menu item.
- `kiya phone task "text" [tool]` one-shot phone agent.

## [4.0.0] — 2026-12-24

### Added
- **Complete agent**: hands-free voice confirmation (the agent speaks its
  proposal, you say «بله»/yes), wake-word loop (`kiya voice wake`),
  never-voice list (SMS/call/share always need typing), PIN/fingerprint
  confirmation (`AK_CONFIRM_MODE`), readonly mode (`AK_PHONE_READONLY=1`),
  full audit log (`kiya audit`) + session memory fed into prompts.
- **Full Termux:API matrix**: torch, SMS list/send, call log/make,
  notification list, wallpaper, screenshot.
- **Shizuku/rish bridge** (`kiya shizuku`): allowlisted system commands,
  screenshot, tap/swipe/type_text/keyevent, GUI agent with screenshot+OCR
  (`kiya phone gui`), automation hooks (Termux:Boot + Termux:Widget),
  remote-access status (Tailscale).
- **Offline local intent engine** (`scripts/intent_local.py`): Persian +
  English rules, so common commands («باتری»، «صدا را زیاد کن», "toast …")
  work even with no AI CLI installed.
- OCR pack (`kiya cyber ocr` installs tesseract inside Ubuntu).

## [3.3.0] — 2026-12-24

### Added
- **Voice agent** (`lib/voice.sh`, `kiya voice` + phone menu): talk to the
  phone — record via Termux:API microphone (sox fallback), transcribe with
  Android speech recognition when available or offline Vosk/Whisper inside
  Ubuntu (`scripts/stt_transcribe.py`, Persian + English models), let the
  phone agent propose one allowlisted action (human confirms), then speak
  the result back with Termux:API TTS (auto fa/en by script).
  `kiya voice status|listen|say|agent|install`.
- **Offline voice pack** (`kiya voice install` →
  `scripts/ubuntu-packs.sh voice`): Vosk in `/opt/voice-venv`, small
  Persian (fa-0.42) + English (en-us-0.15) models in the rootfs;
  faster-whisper supported as a fallback engine by the transcriber.
- Phone actions: `vibrate`, `contacts` (sensitive-confirm).
- `ak_phone_agent_once()` extracted from the agent loop (shared by the
  typed loop and the voice loop; optional `noconfirm` when the task
  itself was already confirmed by voice/keyboard).
- Doctor: voice section (mic/TTS commands, Vosk model presence).
- Docs: `docs/ROADMAP_FA.md` — full 0→100 access roadmap
  (Termux:API → shared storage → Shizuku/rish → wireless ADB → root),
  GUI-agent/vision phase, automation, remote access, security center,
  and prioritised next-step suggestions for this device class.
- Tests: provider+transcriber py_compile, mocked mic record + TTS
  round-trip (35 total).

## [3.2.0] — 2026-12-24

### Added
- Neofetch-style fetch rendering (`lib/logos.sh` rework): big Android robot
  and Ubuntu Circle-of-Friends logos with specs to their right
  (OS/Device/ROM/Baseband/Kernel/Uptime/CPU/GPU/RAM/Battery/Shell on
  Termux; OS/Host/Kernel/Packages/Shell/CPU/Memory/AI-CLI/Size on Ubuntu),
  plus the classic colour-palette rows. Startup screen is responsive:
  dual fetch blocks side-by-side on wide terminals, compact dual logos
  with specs underneath on medium, stacked fetch blocks on phones.
  Splash screens are now full fetch screens for the chosen system.
- **CLI→API provider** (`web/provider.py`, `kiya api`): the phone serves an
  OpenAI-compatible API (`GET /v1/models`,
  `POST /v1/chat/completions`, SSE when `stream:true`). Models route to
  headless AI CLIs inside Ubuntu (MiMo, OpenCode, Claude, Codex, Gemini,
  Aider, Qwen, Copilot) or straight to a direct OpenAI-compatible upstream
  (`api:<model>`). Optional bearer token (`AK_API_TOKEN`), localhost by
  default. See `docs/AI_PROVIDER.md`.
- **AI provider keys** (`ai.env`, editable via `kiya ai providers`):
  `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `ANTHROPIC_API_KEY`, `GEMINI_API_KEY`,
  … synced (chmod 600) into Ubuntu, loaded by bash sessions and the patcher;
  the patcher also generates an OpenCode custom-provider config from them.
- **Toolkit** (`kiya toolkit`): manual programming pack, manual pentest
  packs, manual run helpers (nmap/dig/curl/whatweb/SSL with input
  validation), AI-assisted mode (headless CLI + your task), and autonomous
  agent mode running in `/root/agent-workspace`.
- **Phone agent** (`lib/phone.sh`, `kiya phone`): Termux:API status and
  actions (toast, notification, open URL/app, share, clipboard, wake-lock,
  volume, brightness, camera, location) plus a natural-language agent loop
  where the AI proposes ONE allowlisted JSON action and a human confirms
  before anything runs on the phone. See `docs/PHONE_AGENT.md`.
- Doctor now also checks Termux:API phone commands and the provider/ai.env.
- Tests: Ubuntu splash specs, provider `/v1/models` + chat routing against
  a mocked CLI, phone-agent JSON dispatch, ai.env creation (33 total).

### Changed
- Startup screen: full system specs moved from a strip under the logos
  into proper fetch blocks per system.

## [3.1.0] — 2026-12-24

### Added
- Dual-logo startup screen (`lib/logos.sh`): Android/Termux robot + Ubuntu
  Circle-of-Friends artwork side by side (stacked on narrow terminals),
  each with its own gradient (Android green / Ubuntu orange)
- Per-environment splash screens: choosing Termux shows the Android logo +
  Termux/Android system specs; choosing Ubuntu shows the Ubuntu logo +
  Ubuntu specs (OS from `os-release`, size, shell, AI CLI presence).
  Configurable via `AK_SHOW_SPLASH` / `AK_SPLASH_PAUSE`; preview any time
  with `kiya logos` and `kiya splash [termux|ubuntu]`
- More AI CLI tools inside Ubuntu, installable/runnable from `kiya ai`:
  **OpenCode** (`opencode-ai`), **Codex — OpenAI GPT** (`@openai/codex`),
  **Qwen Code**, **GitHub Copilot CLI** — alongside MiMo, Claude Code,
  Gemini CLI and Aider (8 tools total, each gated by `AK_INSTALL_*`)
- `kiya ai status` one-shot listing every AI CLI's presence in Ubuntu;
  AI submenu now shows installed/missing status per tool
- Doctor and web dashboard now report all AI CLIs in Ubuntu
- Tests: logos render, Termux splash specs, AI-status detection (28 total)

### Changed
- Startup screen is now logos-first with a compact status strip
  (full specs moved to the per-environment splash screens)

## [3.0.0] — 2026-12-24

Complete rewrite of the original AvidKiya/Termux-Ubuntu-Launcher (v2.x).

### Added
- Modular library layout: `lib/config.sh`, `lib/ui.sh`, `lib/utils.sh`,
  `lib/system.sh`, `lib/ubuntu.sh`, `lib/doctor.sh`
- Arrow-key selection menu (↑/↓, j/k, 1–9 jump, q quit) with automatic
  numbered-list fallback for pipes/CI/dumb terminals
- Responsive, centred banner: unicode-aware padding/truncation, native
  true-colour gradient, `NO_COLOR` support (lolcat now optional/off)
- Startup countdown (`AK_MENU_TIMEOUT`) with any-key cancel and configurable
  default action
- System info panel: Android version/device, kernel, CPU, RAM, uptime,
  battery (`termux-battery-status`), storage; optional wttr.in weather
- `kiya` hub with scriptable one-shot commands (`kiya health`,
  `kiya ubuntu info`, `kiya ai mimo`, …)
- Standalone inside-Ubuntu patcher (`scripts/ubuntu-patch.sh`) and tool
  packs (`scripts/ubuntu-packs.sh`) executed from files copied into the
  rootfs — no nested inline quoting
- Fast filesystem-based Ubuntu/MiMo detection (no `proot-distro login` probes)
- Local read-only web dashboard (`web/app.py`, Python stdlib only)
- Doctor/health check with OK/WARN/FAIL summary
- Backup & logging (`~/.termux-kiya/backups/`, `logs/`)
- Automated test suite (24 tests, mocked Termux) + GitHub Actions CI
- Bilingual documentation: `docs/README.fa.md`, `docs/README.en.md`,
  `docs/ARCHITECTURE.md`, `docs/TROUBLESHOOTING.md`
- Installer flags: `--minimal`, `--with-fish`, `--no-fish`, `--skip-pkg`,
  `--dry-run`, `--yes`, `--force-config`
- Uninstaller flags: `--purge`, `--remove-ubuntu`, `--dry-run`
- `update.sh` (`git pull --ff-only` + safe reinstall)

### Changed
- Installer no longer rewrites `~/.bashrc` from zero — inserts/refreshes a
  marked block after a timestamped backup (idempotent)
- Existing user config is preserved on reinstall (copy backed up)
- fish/Ubuntu sessions run as child processes instead of `exec`, so exiting
  returns to the normal Termux shell
- Ubuntu PATH patch unified in `/etc/profile.d/kiya-launcher.sh` (+ fish conf)
- AI tools (MiMo default; Claude/Gemini/Aider optional) driven by config,
  with a final verification table inside Ubuntu

### Fixed
- Installer referenced a missing `web/` directory and aborted — the web
  dashboard now actually exists and is self-contained
- Banner box misalignment with multibyte characters and on narrow/wide
  terminals
- `doctor.sh` printf format mismatches (wrong argument counts/details)
- Countdown key-file persisting between shells (stale "key pressed" state)
- Re-running the installer duplicating the `~/.bashrc` block

### Removed
- Hard dependency on Ruby/lolcat for colours (still supported optionally)
- Destructive config overwrite on install
