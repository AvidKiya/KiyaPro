# English Guide — Kiya Pro

A startup launcher for **Termux** that shows a clean, responsive menu on every
new shell so you can pick:

1. 🐧 **Termux** — the Termux environment (fish + batman theme if enabled)
2. ☣️ **Ubuntu** — a real Ubuntu shell on your phone via `proot-distro`
3. ⚙️ **Ubuntu installer / patcher** — install Ubuntu + dev tools + PATH fix + AI tools
4. 🧰 **Kiya Hub** — the full management hub (`kiya` command)
5. 🚪 **Normal Termux** — plain bash, no menu fuss

---

## Startup screen & logos

The first thing you see in Termux is a startup screen with **two logos**:
the **Android/Termux** robot (green) next to the **Ubuntu** Circle of
Friends (orange) — stacked vertically on narrow phone terminals. Below
them: a compact status strip (Android version, cores, RAM, Ubuntu state),
then the environment menu.

Choosing an environment shows **its own splash screen**:

- **Termux** → Android/Termux logo + Termux/Android system specs
  (Android release, device model, kernel, RAM, battery, storage, Ubuntu state)
- **Ubuntu** → Ubuntu logo + Ubuntu specs (OS name/version from
  `/etc/os-release`, container size, host kernel, arch, shell, and the
  presence of all 8 AI CLIs)

Control it with `AK_SHOW_SPLASH="0"` (off) or `AK_SPLASH_PAUSE="1"`
(wait for Enter). Preview any time:

```bash
kiya logos           # both logos only
kiya splash termux   # Termux splash + specs
kiya splash ubuntu   # Ubuntu splash + specs
```

## Install

```bash
pkg update -y
pkg install -y git
git clone <repo-url> KiyaPro
cd KiyaPro
bash install.sh
```

Close and reopen Termux. If you are currently inside fish, do **not** run
`source ~/.bashrc`; use:

```bash
exec bash -i
```

### Installer options

| Option | Description |
|---|---|
| `--minimal` | Essential packages only, no fish |
| `--no-fish` | Skip fish + Oh My Fish + batman |
| `--with-fish` | fish + Oh My Fish + batman (default) |
| `--skip-pkg` | Skip the `pkg` step (testing / packages already installed) |
| `--dry-run` | Print every planned action without doing it |
| `--yes` | Auto-confirm `pkg upgrade` |
| `--force-config` | Overwrite config from the example (default: keep yours) |

### Safety guarantee

Unlike the original project, this installer **never rewrites `~/.bashrc` from
zero**. It inserts (and refreshes) a marked block and backs up your file first:

```bash
# >>> KIYA_LAUNCHER >>>
...
# <<< KIYA_LAUNCHER <<<
```

Re-running `install.sh` is safe and idempotent, and your existing config is
preserved unless you pass `--force-config`.

---

## First run: installing Ubuntu

1. Open Termux → the launcher menu appears.
2. Choose **3** (Ubuntu installer / patcher) → **Install + patch**.
   - Ubuntu is downloaded via `proot-distro` (~200 MB, needs network).
   - Base/dev tools, a modern Node.js, fish/OMF and — if enabled in config —
     MiMo Code are installed.
3. From now on, option **2** opens your real Ubuntu shell.

Want bare Ubuntu first? Pick “Install Ubuntu” only; patch later any time.

---

## Startup menu

- `↑`/`↓` (or `j`/`k`) to move, `Enter` to select, `q` to quit to plain bash
- Automatically falls back to a numbered list when there is no TTY
- `AK_MENU_TIMEOUT` enables an auto-start countdown — any keypress cancels it
- Exiting fish/Ubuntu returns you to your normal Termux shell (sessions are
  child processes, never `exec`-replaced)

## The `kiya` hub

```bash
kiya                    # interactive main menu
kiya ubuntu             # Ubuntu management menu
kiya ubuntu shell       # enter Ubuntu
kiya ubuntu info        # container status + size
kiya ubuntu patch       # patch / repair Ubuntu
kiya termux             # Termux tools menu
kiya ai                 # AI tools menu
kiya ai mimo            # install/repair MiMo Code
kiya ai claude          # install Claude Code
kiya ai gemini          # install Gemini CLI
kiya ai aider           # install Aider
kiya ai opencode        # install/repair OpenCode
kiya ai codex           # install Codex — OpenAI GPT CLI
kiya ai status          # presence of every AI CLI in Ubuntu
kiya ai all             # install all of the above
kiya dev                # developer pack inside Ubuntu
kiya cyber              # authorised security-lab menu
kiya cyber recon        # recon pack
kiya cyber health       # check installed security tools
kiya health             # full system doctor
kiya web                # local web dashboard
kiya backup             # back up config + bashrc
kiya config             # edit the config file
kiya logs               # view logs
kiya version            # print version
kiya help               # full command list
```

One-shot commands (`kiya health`, `kiya ubuntu info`, …) are scriptable.

---

## Configuration

Config lives at `~/.termux-kiya/config`, created from
[`config.example`](../config.example). Key settings:

```bash
AK_NAME="Kiya Pro"              # display name in banners
AK_UI_LANG="en"                  # menu language: en | fa
AK_UBUNTU_DISTRO="ubuntu"        # proot-distro distribution
AK_STARTUP_MENU="1"              # show menu on shell start (0 = never)
AK_MENU_TIMEOUT="0"              # auto-start countdown in s (0 = wait)
AK_DEFAULT_ACTION="termux"       # termux | ubuntu | plain
AK_ARROW_MENU="1"                # arrow-key menu (0 = always numbered)
AK_GRADIENT="1"                  # true-colour gradient banner
AK_SHOW_SYSTEM_INFO="1"          # device info panel
AK_SHOW_WEATHER="0"              # wttr.in weather panel
AK_WTTR_LOCATION="36.46,52.86"   # coords or city name
AK_AUTO_FISH_AFTER_TERMUX="1"    # drop into fish in Termux
AK_AUTO_FISH_AFTER_UBUNTU="1"    # drop into fish in Ubuntu
AK_INSTALL_FISH_OMF="1"          # fish/OMF/batman during Ubuntu patch
AK_INSTALL_MIMO="1"              # MiMo Code during patch
AK_INSTALL_OPENCODE="0"          # OpenCode during patch
AK_INSTALL_CODEX="0"             # Codex (GPT) during patch
AK_SHOW_SPLASH="1"               # logo+specs splash on entry
AK_INSTALL_CLAUDE="0"            # Claude Code during patch
AK_INSTALL_GEMINI="0"            # Gemini CLI during patch
AK_INSTALL_AIDER="0"             # Aider during patch
AK_BIND_TERMUX_HOME="0"          # expose ~/ at /root/termux-home in Ubuntu
AK_WEB_HOST="127.0.0.1"          # dashboard binds to localhost
AK_WEB_PORT="8765"
```

Disable the launcher for a single shell with `export AK_NO_LAUNCHER=1`.

## AI provider API — your phone as a provider

```bash
kiya api
# http://127.0.0.1:8766/v1  (OpenAI-compatible: /v1/models, /v1/chat/completions)
```

The CLIs installed inside Ubuntu (Claude, OpenCode, Codex, Gemini, MiMo,
Aider, Qwen, Copilot) become callable models, and direct models
(`api:<model>`) go straight to other OpenAI-compatible APIs using the keys
in `ai.env` (`kiya ai providers` to edit). Full guide: [AI_PROVIDER.md](AI_PROVIDER.md)

## Toolkit & phone agent

- `kiya toolkit` — programming + pentest tools in manual / AI / agent modes
- `kiya phone` — control this phone via Termux:API, with a natural-language
  agent loop that always asks for your confirmation. Guide: [PHONE_AGENT.md](PHONE_AGENT.md)
- `kiya voice agent` — talk to it: mic → offline Persian STT (Vosk) →
  agent → spoken reply. Full 0→100 phone-access roadmap: [ROADMAP_FA.md](ROADMAP_FA.md)

## Web dashboard

```bash
kiya web
# http://127.0.0.1:8765
```

Read-only status page (system, Ubuntu/MiMo presence, Termux tools). It runs
on the Python 3 standard library only — no Flask/pip needed — and never
executes anything from the browser. Details: [web/README.md](../web/README.md)

## Health check (doctor)

```bash
kiya health
```

Reports `OK / WARN / FAIL` for required commands, config, the bashrc hook,
Ubuntu/MiMo detection and free disk space — all filesystem-based, no slow
`proot-distro login` probes.

## Backups & logs

- Backups: `~/.termux-kiya/backups/`
- Logs: `~/.termux-kiya/logs/kiya.log`
- Installer/uninstaller backups: `~/.bashrc.pre-kiya-<timestamp>`, `config.pre-kiya-<timestamp>`

## Update

From a git checkout:

```bash
bash update.sh
```

(`git pull --ff-only` + safe re-install; your config and `.bashrc` survive.)

## Uninstall

```bash
bash uninstall.sh                 # safe: removes only our bashrc block + fish hook
bash uninstall.sh --purge         # + delete the whole app directory
bash uninstall.sh --purge --remove-ubuntu
```

Ubuntu removal additionally requires the `--remove-ubuntu` flag **and**
typing `REMOVE`. It is always optional.

## Inside-Ubuntu patcher

`scripts/ubuntu-patch.sh` runs *inside* Ubuntu and:

- `apt update` + base/development tools (gcc, make, cmake, python3, git, …)
- permanent PATH fix in `/etc/profile.d/kiya-launcher.sh` (+ fish hook)
- upgrades Node.js to 22 when the distro version is < 20 (MiMo/Claude/Gemini need it)
- fish + Oh My Fish + batman (optional)
- installs config-enabled AI CLIs (MiMo, OpenCode, Claude Code, Codex GPT, Gemini, Aider, Qwen, Copilot) and fixes their PATHs
- prints a final verification table of everything installed

Security packs (`kiya cyber`) are for **your own systems, CTF/lab
environments, or targets you explicitly have permission to test**. The menu
asks you to type `AUTHORIZED` before running them.

## Quick troubleshooting

| Symptom | Fix |
|---|---|
| No startup menu | Ensure `AK_LAUNCHER_SHOWN`/`AK_NO_LAUNCHER` are unset, `AK_STARTUP_MENU="1"`, and you're in bash (from fish: `exec bash -i`) |
| Ubuntu “not found” | Run `kiya ubuntu info`; if absent use menu option 3 |
| `mimo: command not found` | Run `kiya ai mimo`, then inside Ubuntu check `which mimo` |
| Misaligned banner | Use a Unicode terminal font, or set `AK_GRADIENT="0"` |
| Arrow menu misbehaves | Set `AK_ARROW_MENU="0"` in config |
| Restore my old bashrc | Copy back `~/.bashrc.pre-kiya-*` |

Full guide: [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
