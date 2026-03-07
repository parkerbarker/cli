#!/usr/bin/env bash
# modules/nav.sh — pb nav module
# Requires: z (or compatible frecency tool)
#
# Navigation helpers that wrap z with project-aware context.

set -euo pipefail

cmd="${1:-help}"
shift || true

case "$cmd" in
  help|-h|--help)
    cat <<EOF
Usage: pb nav <subcommand>

Subcommands:
  pb nav help    this message
EOF
    ;;
  *)
    echo "pb nav: unknown subcommand: $cmd" >&2
    echo "Run 'pb nav help' for usage." >&2
    exit 2
    ;;
esac
