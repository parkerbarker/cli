#!/usr/bin/env bash
# commands/cd.sh — print project root for use with cd (sourced by pb)
#
# NOTE: `pb cd` cannot change your shell's working directory because pb runs
# in a subprocess. Use a shell function instead:
#   pcd() { cd "$(pb root)"; }
# Or add to your .zshrc / .bashrc:
#   alias pcd='cd "$(pb root)"'

echo "$PROJECT_ROOT"
