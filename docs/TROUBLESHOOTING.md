# Troubleshooting — Launcher PRO

## The startup menu doesn't appear

1. Make sure you're in **bash**, not fish. Inside fish, `source ~/.bashrc`
   does nothing useful — run `exec bash -i` instead (the installer explains
   this too). The provided fish hook hands over to bash automatically.
2. Check the env guards in a fresh shell:
   ```bash
   echo "$AK_NO_LAUNCHER" "$AK_LAUNCHER_SHOWN" "$AK_STARTUP_MENU"
   ```
   Unset the first two (`unset AK_NO_LAUNCHER AK_LAUNCHER_SHOWN`) and ensure
   `AK_STARTUP_MENU="1"` in `~/.termux-kiya/config`.
3. Confirm the hook exists:
   ```bash
   grep -A3 KIYA_LAUNCHER ~/.bashrc
   ```
   If missing, re-run `bash install.sh`.
4. Non-interactive shells (scripts, `bash -c`) intentionally skip the menu.

## The menu appears twice / loops

`AK_LAUNCHER_SHOWN` prevents this. If you see a loop, your `~/.bashrc` probably
sources `launcher.sh` more than once — check for duplicate blocks and re-run
`install.sh` (it de-duplicates) or `uninstall.sh` + `install.sh`.

## Ubuntu says "not installed" but I installed it

The check looks for the rootfs in both proot-distro layouts:
`$PREFIX/var/lib/proot-distro/containers/ubuntu/rootfs` (proot-distro ≥ 5)
or `$PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu` (older).
On Kiya Pro < 4.4.2 with proot-distro ≥ 5 the new layout was missed —
update (`kiya update`) and re-run `kiya setup`; Ubuntu is detected,
not re-downloaded. Diagnostics:

```bash
kiya ubuntu info
echo "$PREFIX"
ls "$PREFIX/var/lib/proot-distro/containers/" "$PREFIX/var/lib/proot-distro/installed-rootfs/" 2>/dev/null
```

If you installed Ubuntu under a different distro name, set
`AK_UBUNTU_DISTRO="<name>"` in the config.

## Setup looks stuck at "fish + Oh My Fish + batman theme"

That step is cosmetic (shell theme) and downloads from GitHub with all
output silenced, so on a slow/stalled network it can look frozen.
Since 4.4.3 it is bounded by timeouts and skipped automatically, and since 4.4.5 every such install shows a live elapsed-time heartbeat (ticking seconds = downloading, not stuck; on failure the last log lines are shown instead of silence);
since 4.4.4 **every** network install in the patch (AI CLIs, pipx/npm
packs, Vosk voice models) is time-bounded the same way — a stalled
download warns and setup continues, and the final verification table
shows exactly which tools are present. On 4.4.2 or older: wait
2–3 minutes, then press Ctrl+C once or twice —
nothing is damaged (every step is idempotent). Then update and resume:

```bash
kiya update    # or re-run the one-command installer
kiya setup     # finished steps are skipped; AI/voice steps complete
```

## `kiya: command not found` right after updating

The command was renamed from `avid` to `kiya` in 4.4.9 and the
app dir from `~/.termux-avid-kiya` to `~/.termux-kiya` —
install/update migrates both automatically (config/ai.env/logs
preserved, old dir removed). If your current shell still offers
only `avid`, close and reopen Termux (or run `exec bash -i`) so
the refreshed `~/.bashrc` block and PATH take effect. Quick
check: `ls ~/.termux-kiya/bin/kiya && hash -r`.

## Kiya does not open by itself when Termux starts

Both shells can auto-open Kiya — no typing needed:

- **fish:** the installer writes
  `~/.config/fish/conf.d/kiya-launcher.fish`, which opens the hub
  once per Termux session. (It replaced the old hook that
  `exec bash -i`'d into a shell where the menu never showed.)
  If your `~/.bashrc` ends with a manual `fish` line *before* our
  marked block, removing that line is cleaner — the bash menu's
  Termux option already drops into fish when
  `AK_AUTO_FISH_AFTER_TERMUX=1` — but the hub opens either way.
  Your own `.bashrc` lines (screenfetch, weather, figlet…)
  can stay.
- **bash:** the marked `~/.bashrc` block shows the classic
  launcher menu on every interactive shell. For the full hub
  instead, set `AK_STARTUP_HUB="1"` in `~/.termux-kiya/config`.

`AK_STARTUP_MENU=0` in config disables both auto-open paths.

## Voice says ready but English commands fail

Before 4.4.8 the voice pack could print "ready (fa + en models)"
while the English model was actually missing. Run
`kiya voice status` — it now shows fa/en separately. Fix with
`kiya voice install` (fetches only the missing model; routes:
curl → retry → wget → http).

## An AI CLI shows "install failed" but the step moved on

Since 4.4.7 every installer tries a fallback route before giving
up (npm registry → npmmirror mirror; PyPI → aliyun mirror; OMF →
github.com URL), and failures print their real error tail. If a
tool still ends in the verification table as `[ ] not installed`:

```bash
kiya ai status          # what is present right now
kiya ai gemini          # retry just that tool (or qwen/aider/...)
proot-distro login ubuntu -- npm --version   # npm must exist inside Ubuntu
```

On ≤ 4.4.6, `npm` could be missing inside Ubuntu entirely (node
leaked in from Termux via proot PATH, npm did not) — update and
re-run `kiya setup`; the patch now installs nodejs+npm via apt
automatically. Remember `mode=free` intentionally leaves the
paid CLIs (MiMo/Claude/Codex) uninstalled: use
`kiya setup all` for everything.

## `mimo: command not found` inside Ubuntu

```bash
kiya ai mimo        # reinstall/repair + PATH fix + symlink
# inside Ubuntu:
which mimo; ls -l /root/.mimocode/bin/mimo /usr/local/bin/mimo
echo "$PATH"
```

The patcher writes `/etc/profile.d/kiya-launcher.sh` and a fish conf so the
PATH survives new shells — start a fresh Ubuntu session after patching.

## Arrow-key menu glitches in my terminal

Set `AK_ARROW_MENU="0"` in the config to force the numbered menu. Also try
`TERM=xterm-256color`.

## Banner looks misaligned / colours are wrong

- Use a Unicode-capable terminal font.
- `AK_GRADIENT="0"` disables the true-colour gradient.
- `NO_COLOR=1` disables colours entirely (respected everywhere).
- Very narrow terminals (< ~35 cols) truncate long subtitle text with `…`
  by design.

## Weather panel is empty

Weather is **off by default** (`AK_SHOW_WEATHER="0"`). Enable it and check
network access to `wttr.in`; the panel fails silently to a one-line notice
when offline. Location: `AK_WTTR_LOCATION="36.46,52.86"` or a city name.

## `proot-distro install` fails

- Check free space (`kiya health` reports it; Ubuntu needs ~1 GB+ free).
- Check network/DNS inside Termux (`curl -I https://wttr.in`).
- Retry with a clean removal: menu → installer → *Reinstall from zero*.
- Storage permission helps for shared folders: `termux-setup-storage`.

## Web dashboard won't start / port busy

```bash
kiya web            # uses AK_WEB_PORT (default 8765)
# or change the port in config: AK_WEB_PORT="9000"
curl http://127.0.0.1:8765/healthz
```

It binds to `127.0.0.1` by default — opening `http://<phone-ip>:8765` from
another device will not work unless you deliberately change `AK_WEB_HOST`.

## I want my old `.bashrc` back

Every installer/uninstaller run saves a timestamped copy before touching the
file:

```bash
ls -t ~/.bashrc.pre-kiya-* | head -1
cp "$(ls -t ~/.bashrc.pre-kiya-* | head -1)" ~/.bashrc
```

## Exiting Ubuntu/fish closes Termux?

It shouldn't in PRO: sessions are child processes. If an old install is still
in place, re-run the new `install.sh` (it refreshes the launcher).

## Everything is broken — clean reset

```bash
bash uninstall.sh --purge --remove-ubuntu   # type REMOVE when asked
bash install.sh                             # reinstall fresh
```

Your Termux packages themselves are untouched by uninstall; remove them
manually only if you really mean it (`pkg uninstall …`).


## AI provider (`kiya api`) / phone agent

- **`/v1/models` is empty** — no AI CLI is installed in Ubuntu yet, or the
  rootfs wasn't found. Run `kiya ai status`, then `kiya ai opencode` (or any
  tool), and use it once (`kiya ai run-opencode`) to finish its login.
- **Chat returns 401** — `AK_API_TOKEN` is set; send
  `Authorization: Bearer <token>`. Unset the token only on localhost.
- **Chat returns 502 with auth errors** — the CLI inside Ubuntu is not
  logged in. Run it interactively once: `kiya ai run-claude`, etc.
- **`api:<model>` says no key** — put `OPENAI_API_KEY` (and optionally
  `OPENAI_BASE_URL`) in `~/.termux-kiya/ai.env` via `kiya ai providers`.
- **Provider works on the phone but not from my PC** — it's bound to
  `127.0.0.1` by default. Set `AK_API_HOST="0.0.0.0"` **and** a strong
  `AK_API_TOKEN`, same Wi-Fi/LAN only, never expose it to the internet.
- **Phone actions say "Termux:API missing"** — install the Termux:API app
  (F-Droid/GitHub build) + `pkg install termux-api`, then restart Termux.
- **Camera/location refused** — sensitive actions need Android permission
  for Termux:API and an explicit confirmation in the agent loop
  (or `AK_PHONE_CONFIRM="1"` in non-interactive mode).
- **Phone agent returns no JSON** — the chosen CLI replied with prose.
  Try a stronger model (`kiya phone agent claude`) or rephrase the task
  briefly; the raw reply is shown for debugging.


## Voice (`kiya voice`)

- **"No microphone recorder available"** — install the Termux:API app
  (preferred) or `pkg install sox`; grant the microphone permission.
- **Empty transcript** — speak closer/louder, increase
  `AK_VOICE_SECONDS`, check `kiya voice status`; install the offline pack
  with `kiya voice install` (Vosk small-fa model) if Android STT is absent.
- **Transcribe fails inside Ubuntu** — engine missing: `kiya voice install`
  creates `/opt/voice-venv` (Vosk) and downloads fa/en models; re-run it.
- **TTS silent** — `termux-tts-speak` needs the Termux:API app and a TTS
  engine/voice for `AK_VOICE_TTS_LANG` (fa-IR needs a Persian voice in
  Android TTS settings); replies are always printed as text fallback.
- **Roadmap for deeper device access** (Shizuku/ADB/root levels, GUI
  agent, automation): see `docs/ROADMAP_FA.md`.
