# Local Ollama Workflow (`#174`)

Use local Ollama models on Apple Silicon (`http://127.0.0.1:11434`) for bounded first-draft work so hosted quota is saved for architecture, tricky bugs, and final reviews.

## Recommended Model Routing

| `--task` | Default Model | Best Fit |
| :--- | :--- | :--- |
| `code` | `devstral` | First drafts of unit/widget/Patrol tests and small bounded refactors |
| `triage` | `gemma3:27b` | CI / Patrol / Maestro log summaries, CodeRabbit minor-nit triage, status notes |
| `compress` | `qwen2.5-coder:7b` | Fast verbose log compression when RAM is tight |

## Quick Usage

```bash
# Summarize a verbose test log into concise bullets
dart run tool/ollama_triage.dart --task triage --input /tmp/ci_failure.log

# Draft a first-pass widget test with devstral
dart run tool/ollama_triage.dart --task code --prompt "Draft a Flutter widget test for ..."

# Compress a long build output quickly
dart run tool/ollama_triage.dart --task compress --input /tmp/build.log
```

## Guardrails

- **Loopback-only:** `tool/ollama_triage.dart` refuses non-loopback `--host` values.
- **Zero secrets in prompts:** Never paste `.env` contents, tokens, private keys, or private links; the CLI rejects common secret prefixes before issuing a request.
- **Always verify drafts:** Treat local model output as a first draft — run `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos`, and `dart test` / `flutter test` before committing.
- **HookWidget discipline:** Call hooks unconditionally at the top of `build`, use `useTextEditingController` / `useState` / `useEffect` cleanup, and never call `setState` inside a `HookWidget`.
