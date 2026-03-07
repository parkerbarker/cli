#!/usr/bin/env bash
# lib/core.sh — project root resolution and config loading
# Sourced by pb before dispatch. Sets PROJECT_ROOT, WORK_DIR, and optional vars.

resolve_project_root() {
  if [[ -n "${PROJECT_ROOT:-}" ]]; then
    echo "$PROJECT_ROOT"
    return
  fi
  local dir="${1:-$PWD}"
  while [[ -n "$dir" ]] && [[ "$dir" != "/" ]]; do
    if [[ -f "$dir/.pb" ]]; then
      local root
      root=$(grep -E '^PROJECT_ROOT=' "$dir/.pb" 2>/dev/null | head -1 | cut -d= -f2- | tr -d '"' | tr -d "'")
      if [[ -n "$root" ]]; then
        echo "$root"
        return
      fi
      # .pb exists but no PROJECT_ROOT set — use its directory
      echo "$dir"
      return
    fi
    if [[ -f "$dir/.pb_root" ]]; then
      cat "$dir/.pb_root"
      return
    fi
    dir="${dir%/*}"
  done
  echo "${PWD}"
}

# Load per-repo config if present (overrides pb defaults)
if [[ -f "${PWD}/.pb" ]]; then
  set -a
  # shellcheck source=/dev/null
  source "${PWD}/.pb" 2>/dev/null || true
  set +a
fi

# pb system defaults — override any of these in a project .pb file
PROJECT_ROOT="${PROJECT_ROOT:-$(resolve_project_root)}"
WORK_DIR="${WORK_DIR:-$PROJECT_ROOT}"
SERVICE_NAME="${SERVICE_NAME:-}"
SERVICE_MANAGER="${SERVICE_MANAGER:-systemctl}"
LOG_FILE="${LOG_FILE:-}"

export PROJECT_ROOT WORK_DIR SERVICE_NAME SERVICE_MANAGER LOG_FILE
