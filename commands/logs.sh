#!/usr/bin/env bash
# commands/logs.sh — tail project log file (sourced by pb)
# Requires: LOG_FILE set in .pb or env

if [[ -z "${LOG_FILE:-}" ]]; then
  echo "No LOG_FILE set (in env or .pb)." >&2
  exit 1
fi
if [[ ! -f "$LOG_FILE" ]]; then
  echo "Log file not found: $LOG_FILE" >&2
  exit 1
fi

lines="${1:-100}"
shift 2>/dev/null || true
tail -n "$lines" "$LOG_FILE" "$@"
