#!/usr/bin/env bash
# commands/env.sh — print resolved project environment (sourced by pb)

echo "Project environment"
echo "-------------------"
printf "%-16s %s\n" "PROJECT_ROOT:" "$PROJECT_ROOT"
printf "%-16s %s\n" "WORK_DIR:"     "$WORK_DIR"
printf "%-16s %s\n" "SERVICE_NAME:" "${SERVICE_NAME:-<not set>}"
printf "%-16s %s\n" "SERVICE_MGR:"  "$SERVICE_MANAGER"
printf "%-16s %s\n" "LOG_FILE:"     "${LOG_FILE:-<not set>}"
if service_available; then
  printf "%-16s %s\n" "Service:" "available"
else
  printf "%-16s %s\n" "Service:" "not configured or not available"
fi
