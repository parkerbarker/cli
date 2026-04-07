#!/usr/bin/env bash
# modules/ai.sh — pb ai module
# Requires: claude (Claude Code CLI — https://claude.ai/code)
#
# Wraps the Claude Code CLI with project context (runs from PROJECT_ROOT).

set -euo pipefail

# ── model aliases (update here when versions change) ──────────────────────────

MODEL_OPUS="claude-opus-4-6"
MODEL_SONNET="claude-sonnet-4-6"
MODEL_HAIKU="claude-haiku-4-5"

# ── helpers ───────────────────────────────────────────────────────────────────

_ai_require_claude() {
  if ! command -v claude &>/dev/null; then
    echo "pb ai: 'claude' not found. Install Claude Code: https://claude.ai/code" >&2
    exit 1
  fi
}

_ai_cd_project() {
  if [[ -n "${PROJECT_ROOT:-}" ]]; then
    cd "$PROJECT_ROOT"
  fi
}

_ai_help() {
  cat <<EOF
Usage: pb ai [subcommand] [flags...]

Subcommands:
  chat              Start an interactive Claude Code session (default)
  ask <prompt>      One-shot prompt, prints response and exits
  run <task>        Run an agentic task non-interactively
  continue          Resume the last conversation interactively
  resume [id]       Resume a specific session by ID (omit id to use last)

Model shortcuts (all open an interactive session):
  opus              Use $MODEL_OPUS   — most capable
  sonnet            Use $MODEL_SONNET — balanced
  haiku             Use $MODEL_HAIKU  — fastest

Flags for ask / run (must appear before the prompt):
  --json            Output response as JSON
  --system <txt>    Set a custom system prompt
  --verbose         Show full tool call trace (useful for debugging agentic runs)

Flags for run only:
  --turns <n>       Max agentic turns before stopping (default: 10; raise for
                    complex multi-step tasks)

All subcommands forward any unrecognised flags directly to claude.

Examples:
  pb ai
  pb ai opus
  pb ai ask "what does this service do?"
  pb ai ask --json "summarise the last commit"
  pb ai ask --system "be concise" "explain the auth flow"
  pb ai run "add docstrings to every public function in lib/"
  pb ai run --turns 30 "refactor the logging module"
  pb ai continue
  pb ai resume abc123
EOF
}

# Shared flag parsing and exec for non-interactive subcommands (ask / run).
# Usage: _ai_noninteractive <mode> [flags...] <prompt>
#   mode = "ask" | "run"
_ai_noninteractive() {
  local mode="$1"; shift

  local json=false system_prompt="" verbose=false turns=10

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --json)
        json=true; shift ;;
      --system)
        if [[ $# -lt 2 ]]; then
          echo "pb ai: --system requires a value" >&2; exit 2
        fi
        system_prompt="$2"; shift 2 ;;
      --verbose)
        verbose=true; shift ;;
      --turns)
        if [[ $# -lt 2 ]] || ! [[ "$2" =~ ^[0-9]+$ ]]; then
          echo "pb ai: --turns requires a positive integer" >&2; exit 2
        fi
        turns="$2"; shift 2 ;;
      *) break ;;
    esac
  done

  if [[ $# -eq 0 ]]; then
    case "$mode" in
      ask) echo "Usage: pb ai ask [--json] [--system <txt>] [--verbose] <prompt>" >&2 ;;
      run) echo "Usage: pb ai run [--json] [--system <txt>] [--turns <n>] [--verbose] <task>" >&2 ;;
    esac
    exit 2
  fi

  local input="$1"; shift
  local -a args=(-p "$input")
  [[ "$mode" == "run" ]]     && args+=(--max-turns "$turns")
  [[ "$json" == true ]]      && args+=(--output-format json)
  [[ -n "$system_prompt" ]]  && args+=(--system-prompt "$system_prompt")
  [[ "$verbose" == true ]]   && args+=(--verbose)
  exec claude "${args[@]}" "$@"
}

# ── dispatch ──────────────────────────────────────────────────────────────────

cmd="${1:-chat}"
shift || true

# Handle help before requiring claude to be installed.
case "$cmd" in
  help|-h|--help) _ai_help; exit 0 ;;
esac

_ai_require_claude
_ai_cd_project

case "$cmd" in

  # ── interactive sessions ──────────────────────────────────────────────────

  chat)
    exec claude "$@"
    ;;

  opus)
    exec claude --model "$MODEL_OPUS" "$@"
    ;;

  sonnet)
    exec claude --model "$MODEL_SONNET" "$@"
    ;;

  haiku)
    exec claude --model "$MODEL_HAIKU" "$@"
    ;;

  continue)
    exec claude --continue "$@"
    ;;

  resume)
    if [[ $# -gt 0 ]]; then
      session_id="$1"; shift
      exec claude --resume "$session_id" "$@"
    else
      exec claude --continue "$@"
    fi
    ;;

  # ── non-interactive ───────────────────────────────────────────────────────

  ask)
    _ai_noninteractive ask "$@"
    ;;

  run)
    _ai_noninteractive run "$@"
    ;;

  *)
    echo "pb ai: unknown subcommand: $cmd" >&2
    echo "Run 'pb ai help' for usage." >&2
    exit 2
    ;;
esac
