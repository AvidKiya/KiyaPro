# shellcheck shell=bash
# ─────────────────────────────────────────────────────────────
#  Kiya Pro
#  lib/ai_catalog.sh · which AI CLIs have FREE routes (Dec 2026)
#
#  Badges shown in every AI picker/menu:
#    [FREE★]  free models built in, no key / no sign-in needed
#    [FREE*]  a free route exists (free tier / free plan / local model)
#    [PLAN]   paid subscription plan or per-token API
#    [PAID]   paid only (local-model workaround noted separately)
#  Free tiers change often — ak_ai_free_note() says where to check.
# ─────────────────────────────────────────────────────────────

[ -n "${AK_AI_CATALOG_LOADED:-}" ] && return 0 2>/dev/null || true
AK_AI_CATALOG_LOADED=1

ak_ai_cost_label() { # TOOL -> short badge for menus
  case "$1" in
    opencode) printf '[FREE★]' ;;
    gemini)   printf '[FREE*]' ;;
    copilot)  printf '[FREE*]' ;;
    aider)    printf '[FREE*]' ;;
    qwen)     printf '[FREE*]' ;;
    mimo)     printf '[PLAN]' ;;
    claude)   printf '[PAID]' ;;
    codex)    printf '[PAID]' ;;
    *)        printf '[?]' ;;
  esac
}

ak_ai_is_free_route() { # TOOL -> 0 if some free route exists
  case "$1" in
    opencode|gemini|copilot|aider|qwen) return 0 ;;
    *) return 1 ;;
  esac
}

ak_ai_free_note() { # TOOL -> one-line explanation of the free route / cost
  case "$1" in
    opencode)
      printf 'Free models built in, NO key/sign-in (big-pickle, deepseek-v4.1-flash-free, glm-5.3-flash-free, mimo-v2.6-flash-free, hy4-flash-free, nemotron-3.5-*-free…). Official OpenCode CLI only; some free models may train on your data. Live list inside Ubuntu: opencode models' ;;
    gemini)
      printf 'Free routes: Gemini API free tier (Flash models, limited req/day) with a free GOOGLE_API_KEY in ai.env. Personal Google login changed in 2026 (moved to Antigravity) — check /stats inside the CLI.' ;;
    copilot)
      printf 'Copilot Free plan includes the CLI: limited GitHub AI Credits, auto model selection only. Students: Copilot Student free. Just /login inside the CLI.' ;;
    aider)
      printf 'Free routes: OpenRouter :free models (free OpenRouter key in ai.env, ~50 req/day) or a local Ollama model. e.g. aider --model openrouter/<model>:free' ;;
    qwen)
      printf 'Free OAuth tier ended Apr 2026. Free routes: OpenRouter :free models, Groq free plan (qwen3.8-27b), or local Ollama. Put the key in ai.env, then /auth in Qwen.' ;;
    mimo)
      printf 'CLI itself free; models need Xiaomi Token Plan (from $6/mo) or API billing. FREE mirror: OpenCode includes mimo-v2.6-flash-free.' ;;
    claude)
      printf 'PAID: Claude Pro/Max/Ultra or Anthropic API credits. Free only by routing the CLI to a LOCAL model (Ollama, unofficial).' ;;
    codex)
      printf 'PAID: ChatGPT Plus $\u200b+ or OpenAI API. Free local route: codex --oss with Ollama/LM Studio (no account).' ;;
    *)
      printf '%s' "$1" ;;
  esac
}

ak_ai_free_models() { # TOOL -> known free model ids / routes (snapshot, may change)
  case "$1" in
    opencode)
      printf '%s\n' "opencode/big-pickle" "opencode/deepseek-v4.1-flash-free" \
        "opencode/glm-5.3-flash-free" "opencode/mimo-v2.6-flash-free" \
        "opencode/hy4-flash-free" "opencode/nemotron-3.5-lightning-free" \
        "opencode/nemotron-3.5-super-vl-free" "opencode/iceman-free" \
        "opencode/flint-40b-free" "opencode/longcat-2.5-free" "opencode/beam-free" ;;
    gemini)
      printf '%s\n' "Gemini API free tier: Flash models (set GOOGLE_API_KEY)" "Gemini Code Assist (account-dependent)" ;;
    copilot)
      printf '%s\n' "Copilot Free: auto model selection (limited AI credits)" "Copilot Student: auto model selection, free for verified students" ;;
    aider)
      printf '%s\n' "openrouter/*:free (any :free model on OpenRouter)" "ollama_chat/<local-model> (fully local, no key)" ;;
    qwen)
      printf '%s\n' "openrouter/*:free" "groq: qwen/qwen3.8-27b (free plan)" "local Ollama qwen3-coder" ;;
    mimo)
      printf '%s\n' "via OpenCode: opencode/mimo-v2.6-flash-free" "TTS series: limited-time free in Token Plan" ;;
    claude)
      printf '%s\n' "(no free Claude models — local Ollama routing only)" ;;
    codex)
      printf '%s\n' "(no free OpenAI models — codex --oss local Ollama/LM Studio only)" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

ak_ai_show_free_catalog() {
  printf '\n%s🆓 AI CLI cost catalog — free routes first%s\n' "$AK_C_BOLD" "$AK_C_RESET"
  printf '  Prices/tiers change often; the badge is a snapshot (Dec 2026).\n'
  printf '  [FREE★] works instantly, no key · [FREE*] free route needs a free key/plan or local model · [PLAN]/[PAID] subscription or API billing\n\n'
  local t
  for t in opencode copilot aider gemini qwen mimo codex claude; do
    printf '  %s %-22s %s\n' "$(ak_ai_cost_label "$t")" "$(ak_ai_label "$t" 2>/dev/null || printf '%s' "$t")" "$(ak_ai_free_note "$t")"
    printf '    models: %s\n' "$(ak_ai_free_models "$t" | tr '\n' ' ' | sed 's/ *$//')"
  done
  printf '\n  Tip: keys go in ~/.termux-avid-kiya/ai.env (chmod 600) — never commit that file.\n'
  printf '  OpenCode free models are live-listed with:  avid ubuntu shell  →  opencode models\n\n'
}
