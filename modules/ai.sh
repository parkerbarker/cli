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

Skill management:
  skill list           List available skills (personal + project)
  skill create <name>  Scaffold a new skill in .claude/skills/<name>/
  skill run [flags] <name> [args...]
                       Invoke a skill non-interactively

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

# ── skill helpers ─────────────────────────────────────────────────────────────

# Parse a single field from SKILL.md YAML frontmatter.
_ai_skill_frontmatter() {
  local file="$1" field="$2"
  awk -v field="$field" '
    /^---/ { block++; next }
    block == 1 && $0 ~ "^" field ":" {
      sub("^" field ":[[:space:]]*", "")
      gsub(/^"|"$/, "")
      print; exit
    }
    block == 2 { exit }
  ' "$file"
}

_ai_skill_list() {
  local -a sources=()
  [[ -d "$HOME/.claude/skills" ]] && sources+=("personal:$HOME/.claude/skills")
  local proj_skills="${PROJECT_ROOT:-$(pwd)}/.claude/skills"
  [[ -d "$proj_skills" ]] && sources+=("project:$proj_skills")

  if [[ ${#sources[@]} -eq 0 ]]; then
    echo "No skill directories found."
    echo "Create one with: pb ai skill create <name>"
    return
  fi

  for entry in "${sources[@]}"; do
    local scope="${entry%%:*}" dir="${entry#*:}"
    printf "\n── %s (%s) ──\n" "$scope" "$dir"
    local found=0
    for skill_dir in "$dir"/*/; do
      [[ -d "$skill_dir" ]] || continue
      local skill_file="$skill_dir/SKILL.md"
      [[ -f "$skill_file" ]] || continue
      found=1
      local name description
      IFS=$'\n' read -r name description < <(awk '
        /^---/ { block++; next }
        block == 1 && /^name:/        { sub(/^name:[[:space:]]*/,"");        gsub(/^"|"$/,""); name=$0 }
        block == 1 && /^description:/ { sub(/^description:[[:space:]]*/,""); gsub(/^"|"$/,""); desc=$0 }
        block == 2 { exit }
        END { print name; print desc }
      ' "$skill_file")
      [[ -z "$name" ]] && name="$(basename "${skill_dir%/}")"
      printf "  %-20s %s\n" "$name" "${description:-(no description)}"
    done
    (( found )) || echo "  (none)"
  done
  echo
}

_ai_skill_create() {
  local name="${1:-}"
  if [[ -z "$name" ]]; then
    echo "Usage: pb ai skill create <name>" >&2
    exit 2
  fi

  local target="${PROJECT_ROOT:-$(pwd)}/.claude/skills/$name"
  if [[ -d "$target" ]]; then
    echo "pb ai: skill '$name' already exists at $target" >&2
    exit 1
  fi

  mkdir -p "$target"
  cat > "$target/SKILL.md" <<SKILLEOF
---
name: $name
description: "Describe what this skill does and when to invoke it"
allowed-tools: Read Grep Glob
---

## Instructions

Add your skill instructions here. Use \$ARGUMENTS to reference user-supplied arguments.
SKILLEOF
  echo "Created: $target/SKILL.md"
}

_ai_skill_run() {
  local -a flags=()

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --json|--verbose) flags+=("$1"); shift ;;
      --turns)
        if [[ $# -lt 2 ]] || ! [[ "$2" =~ ^[0-9]+$ ]]; then
          echo "pb ai: --turns requires a positive integer" >&2; exit 2
        fi
        flags+=("$1" "$2"); shift 2 ;;
      *) break ;;
    esac
  done

  local name="${1:-}"
  if [[ -z "$name" ]]; then
    echo "Usage: pb ai skill run [--json] [--turns <n>] [--verbose] <name> [args...]" >&2
    exit 2
  fi
  shift

  local prompt="/$name"
  [[ $# -gt 0 ]] && prompt="$prompt $*"
  _ai_noninteractive run "${flags[@]}" "$prompt"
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

  # ── skill management ─────────────────────────────────────────────────────

  skill)
    skill_cmd="${1:-}"
    shift || true
    case "$skill_cmd" in
      list)   _ai_skill_list ;;
      create) _ai_skill_create "$@" ;;
      run)    _ai_skill_run "$@" ;;
      ""|help)
        echo "Usage: pb ai skill <list|create|run>"
        echo "  list                List available skills (personal + project)"
        echo "  create <name>       Scaffold a new skill in .claude/skills/<name>/"
        echo "  run [flags] <name> [args...]"
        echo "                      Invoke a skill non-interactively"
        ;;
      *)
        echo "pb ai skill: unknown subcommand: $skill_cmd" >&2
        echo "Run 'pb ai skill help' for usage." >&2
        exit 2 ;;
    esac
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
