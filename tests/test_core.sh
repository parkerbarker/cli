#!/usr/bin/env bash
# tests/test_core.sh — tests for core project root resolution and config loading

set -euo pipefail

PB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
pass=0; fail=0

check() {
  local desc="$1" expected="$2" actual="$3"
  if [[ "$actual" == "$expected" ]]; then
    echo "  PASS: $desc"
    (( pass++ )) || true
  else
    echo "  FAIL: $desc"
    echo "        expected: $expected"
    echo "        actual:   $actual"
    (( fail++ )) || true
  fi
}

echo "--- core tests ---"

# Test: resolve_project_root falls back to PWD when no config found
(
  source "$PB_DIR/lib/core.sh"
  check "fallback to PWD" "$PWD" "$(resolve_project_root)"
)

echo ""
echo "Results: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
