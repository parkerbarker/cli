#!/usr/bin/env bash
# modules/gh.sh — pb gh module
# Requires: gh
# Optional env: GH_TOKEN
#
# Project-aware GitHub CLI wrapper. Uses PROJECT_ROOT as repo context.

set -euo pipefail

cmd="${1:-help}"
shift || true

case "$cmd" in
  help|-h|--help)
    cat <<EOF
Usage: pb gh <subcommand>

Subcommands:
  pb gh help    this message
EOF
    ;;
  *)
    echo "pb gh: unknown subcommand: $cmd" >&2
    echo "Run 'pb gh help' for usage." >&2
    exit 2
    ;;
esac
