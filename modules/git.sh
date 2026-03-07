#!/usr/bin/env bash
# modules/git.sh — pb git module
# Requires: git
#
# Project-aware git helpers. Runs in the context of PROJECT_ROOT.

set -euo pipefail

cmd="${1:-help}"
shift || true

case "$cmd" in
  help|-h|--help)
    cat <<EOF
Usage: pb git <subcommand>

Subcommands:
  pb git help    this message
EOF
    ;;
  *)
    echo "pb git: unknown subcommand: $cmd" >&2
    echo "Run 'pb git help' for usage." >&2
    exit 2
    ;;
esac
