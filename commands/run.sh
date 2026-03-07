#!/usr/bin/env bash
# commands/run.sh — run a command inside WORK_DIR (sourced by pb)

if [[ $# -eq 0 ]]; then
  echo "Usage: pb run <command> [args...]" >&2
  exit 1
fi

run_in_project "$@"
