#!/usr/bin/env bash
# pb — project CLI dispatcher
# Usage: pb <command> [args...]

set -e

# Resolve pb installation directory
PB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PB_DIR

# Load core: project root resolution and config
# shellcheck source=lib/core.sh
source "$PB_DIR/lib/core.sh"

# Load service helpers
# shellcheck source=lib/service.sh
source "$PB_DIR/lib/service.sh"

cmd="${1:-help}"
shift 2>/dev/null || true

# Dispatch to built-in command (sourced — has access to lib functions and env)
if [[ -f "$PB_DIR/commands/$cmd.sh" ]]; then
  # shellcheck source=/dev/null
  source "$PB_DIR/commands/$cmd.sh"
  exit 0
fi

# Dispatch to module (subprocess — env vars exported by core are available)
if [[ -x "$PB_DIR/modules/$cmd.sh" ]]; then
  export PB_MODULE="$cmd"
  exec "$PB_DIR/modules/$cmd.sh" "$@"
fi

echo "pb: unknown command: $cmd" >&2
echo "Run 'pb help' for usage." >&2
exit 1
