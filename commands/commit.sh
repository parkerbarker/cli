#!/usr/bin/env bash
# commands/commit.sh — git commit in PROJECT_ROOT (sourced by pb)
# Passes all args through to git commit; opens interactive editor when no -m given.

git -C "$PROJECT_ROOT" commit "$@"
