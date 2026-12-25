# Contributing

Thanks for helping improve Kiya Pro!

## Ground rules

1. **Never rewrite the user's `~/.bashrc` from zero.** All hooks go through
   the marked block (`# >>> AVID_KIYA_LAUNCHER >>>`) with a backup first.
2. **Never clobber an existing user config** on install.
3. Interactive-only code (menus) must degrade gracefully: non-TTY →
   numbered prompts, `TERM=dumb`/`NO_COLOR` → plain text.
4. Destructive actions need typed confirmations.
5. Code that runs *inside* Ubuntu (`scripts/ubuntu-*.sh`) must stay
   standalone — it cannot source Termux-side libs.

## Style

- Bash with `set -u` where feasible; quote everything; local variables.
- ShellCheck-clean at `-S warning` (CI enforces it):
  ```bash
  shellcheck -S warning -x install.sh uninstall.sh update.sh bin/avid lib/*.sh scripts/*.sh tests/*.sh
  ```
- Functions are namespaced `ak_*`; libraries use load-guards.
- English comments in code; docs in both English and Persian are welcome.

## Before opening a PR

```bash
bash tests/run_tests.sh   # must be green (35 tests)
bash install.sh --dry-run # sanity-check the installer plan
```

The test suite uses a throwaway `HOME` with mocked `pkg`/`proot-distro` —
it will not touch your real Termux setup. Set `TEST_KEEP=1` to keep the
sandbox for debugging.

## Adding config options

1. Add the default in `lib/config.sh` (and normalise booleans there).
2. Document it in `config.example` and both `docs/README.*.md` files.
3. Add a `CHANGELOG.md` entry under a new **Unreleased** heading.
