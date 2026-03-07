#!/usr/bin/env bash
# commands/version.sh — print pb version (sourced by pb)

if [[ -n "${PB_VERSION:-}" ]]; then
  # Running from a single-file bundle (version baked in at build time)
  echo "$PB_VERSION"
else
  # Running from source tree
  cat "$PB_DIR/VERSION"
fi
