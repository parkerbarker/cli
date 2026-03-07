#!/usr/bin/env bash
# tests/test_modules.sh — tests for pb modules

set -euo pipefail

PB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
pass=0; fail=0

check() {
  local desc="$1" expected_exit="$2"
  shift 2
  if "$@" >/dev/null 2>&1; then
    actual_exit=0
  else
    actual_exit=$?
  fi
  if [[ "$actual_exit" == "$expected_exit" ]]; then
    echo "  PASS: $desc"
    (( pass++ )) || true
  else
    echo "  FAIL: $desc (exit $actual_exit, expected $expected_exit)"
    (( fail++ )) || true
  fi
}

echo "--- module tests ---"

# Test: each module responds to help with exit 0
for f in "$PB_DIR/modules"/*.sh; do
  [[ -x "$f" ]] || continue
  name="$(basename "$f" .sh)"
  check "$name help exits 0" 0 "$f" help
done

echo ""
echo "Results: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
