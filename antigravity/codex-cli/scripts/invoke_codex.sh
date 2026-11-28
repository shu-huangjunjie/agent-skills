#!/usr/bin/env bash
# Cross-platform POSIX/Bash wrapper for OpenAI Codex CLI (`exec`, `illustrate`, `review`, `doctor`).
set -euo pipefail

MODE="exec"
WORKSPACE="$(pwd)"
SANDBOX="workspace-write"
PROMPT_FILE=""
OUTPUT_DIR=""
MODEL=""
REASONING=""
OUTPUT_LAST_MSG=""
CODEX_BIN="${CODEX_CLI_PATH:-codex}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode) MODE="${2,,}"; shift 2 ;;
    --workspace|-C) WORKSPACE="$2"; shift 2 ;;
    --sandbox|-s) SANDBOX="$2"; shift 2 ;;
    --prompt-file) PROMPT_FILE="$2"; shift 2 ;;
    --output-dir) OUTPUT_DIR="$2"; shift 2 ;;
    --model|-m) MODEL="$2"; shift 2 ;;
    --reasoning) REASONING="$2"; shift 2 ;;
    --output-last-message|-o) OUTPUT_LAST_MSG="$2"; shift 2 ;;
    --codex-bin) CODEX_BIN="$2"; shift 2 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

if [[ "$MODE" == "doctor" ]]; then
  "$CODEX_BIN" --version
  "$CODEX_BIN" login status
  exit 0
fi

ARGS=("exec")
if [[ "$MODE" == "review" ]]; then
  ARGS+=("review")
fi
ARGS+=("-C" "$WORKSPACE")
if [[ ! -d "$WORKSPACE/.git" ]]; then
  ARGS+=("--skip-git-repo-check")
fi
if [[ "$MODE" != "review" ]]; then
  ARGS+=("-s" "$SANDBOX")
  if [[ -n "$OUTPUT_DIR" ]]; then
    mkdir -p "$OUTPUT_DIR"
    ARGS+=("--add-dir" "$OUTPUT_DIR")
  fi
fi
ARGS+=("--color" "never")
[[ -n "$MODEL" ]] && ARGS+=("-m" "$MODEL")
[[ -n "$REASONING" ]] && ARGS+=("-c" "model_reasoning_effort=\"$REASONING\"")
[[ -n "$OUTPUT_LAST_MSG" ]] && ARGS+=("-o" "$OUTPUT_LAST_MSG")

if [[ -n "$PROMPT_FILE" ]]; then
  ARGS+=("-")
  "$CODEX_BIN" "${ARGS[@]}" < "$PROMPT_FILE"
else
  "$CODEX_BIN" "${ARGS[@]}"
fi
