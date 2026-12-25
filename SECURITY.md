# Security policy

This project controls **your own phone** (Termux:API actions, optional
Shizuku bridge) and runs AI agents inside a proot Ubuntu sandbox.
Security is a core feature, not an afterthought:

- **No secrets in git.** `ai.env` and your personal `config` are git-ignored
  and must never be committed. The installer stores them with mode `600`.
- **Human confirmation.** AI-proposed phone actions require confirmation
  (typed, PIN, fingerprint, or voice «بله»). SMS/call/share are never
  approved by voice alone.
- **Readonly mode.** `AK_PHONE_READONLY=1` blocks every mutating agent
  action; only read/report actions run.
- **Audit log.** Every agent action (run/refused/blocked) is recorded in
  `~/.termux-avid-kiya/audit.log` (`avid audit`).
- **Allowlist, not arbitrary shell.** The phone agent may only propose
  allowlisted JSON actions — it never receives direct shell access to the
  Android side. Ubuntu-side agent work happens inside the proot sandbox.
- **Provider API.** The local AI provider (`avid api`) binds to
  `127.0.0.1` by default and supports a bearer token (`AK_API_TOKEN`).

## Reporting a vulnerability

Open a private security advisory on GitHub, or an issue with minimal
details if it is not exploitable. Please do not post API keys, tokens,
phone numbers or private files in public issues.

## Safe use notes

- Only run AI agents / pentest toolkit tasks on systems you own or are
  authorised to test.
- Free-tier AI models may use your prompts to improve the model — avoid
  sending secrets to free endpoints.
- Review the audit log after agent sessions: `avid audit`.

## Residual risks (by design — know them)

- **Localhost is a trust boundary, not a wall.** On Android, other apps
  with the INTERNET permission can reach `127.0.0.1` services. The AI
  provider therefore **refuses to start on a non-loopback bind without
  `AK_API_TOKEN`**, and warns when no token is set even on loopback.
  Set a token if you install untrusted apps.
- **Wake-word listening is ambient.** In hands-free mode, speech near the
  phone (TV, another person) that says the wake word + a task + «بله»
  could get a non-sensitive action approved. The never-voice list
  (SMS/call/share) still demands typing; for unattended use set
  `AK_CONFIRM_MODE=pin` (or fingerprint) and/or `AK_PHONE_READONLY=1`.
- **Supply chain.** `install-remote.sh` and the Ubuntu patch use
  `curl | bash` from official HTTPS endpoints (GitHub, NodeSource,
  MiMo/OpenCode installers, Vosk models). Pin `AVID_BRANCH` to a release
  tag if you want an immutable snapshot instead of `main`.
- **Libraries are same-user trusted code.** `ak_phone_execute_json` is
  the low-level executor; confirmation lives in the agent layer
  (`ak_phone_agent_once`). Readonly mode is enforced in both layers.
