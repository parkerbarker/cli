#!/usr/bin/env bash
# lib/service.sh — service management helpers (systemctl/launchctl)
# Sourced by pb. Requires SERVICE_NAME and SERVICE_MANAGER from lib/core.sh.

run_in_project() {
  ( cd "$WORK_DIR" && "$@" )
}

service_available() {
  [[ -n "$SERVICE_NAME" ]] || return 1
  case "$SERVICE_MANAGER" in
    systemctl)  command -v systemctl >/dev/null 2>&1 ;;
    launchctl)  command -v launchctl >/dev/null 2>&1 ;;
    *)          false ;;
  esac
}

service_run() {
  local action="$1"
  if [[ -z "$SERVICE_NAME" ]]; then
    echo "No service configured (set SERVICE_NAME in .pb)." >&2
    return 1
  fi
  if ! service_available; then
    echo "\`$SERVICE_MANAGER\` not available on this system." >&2
    return 1
  fi
  case "$SERVICE_MANAGER" in
    systemctl)  sudo systemctl "$action" "$SERVICE_NAME" ;;
    launchctl)  launchctl "$action" "$SERVICE_NAME" ;;
    *)          echo "Unknown SERVICE_MANAGER: $SERVICE_MANAGER" >&2; return 1 ;;
  esac
}
