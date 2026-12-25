## What changes

<!-- One or two sentences. Link the issue if there is one. -->

## Checklist

- [ ] `bash -n` clean on every touched shell file
- [ ] ShellCheck clean: `shellcheck -S warning -x install.sh uninstall.sh update.sh bin/kiya lib/*.sh scripts/*.sh tests/run_tests.sh`
- [ ] `bash tests/run_tests.sh` passes
- [ ] No secrets added (`ai.env`, tokens, personal config)
- [ ] Docs/help updated when behaviour changes; CHANGELOG entry added
- [ ] Version bumped (config `AK_VERSION`, README badge, web server versions)
