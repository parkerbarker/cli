#!/usr/bin/env bash
# commands/help.sh — print pb usage (sourced by pb)

_modules=""
if [[ -d "$PB_DIR/modules" ]]; then
  for f in "$PB_DIR/modules"/*.sh; do
    [[ -x "$f" ]] || continue
    _modules+="  pb $(basename "$f" .sh) ...
"
  done
fi

cat <<EOF
pb — project CLI

Usage: pb <command> [args]

Built-in commands:
  pb help              this message
  pb env               show resolved project config
  pb root              print project root (use: cd \$(pb root))
  pb run CMD [args]    run CMD inside WORK_DIR
  pb status            service status  (requires SERVICE_NAME)
  pb start             start service
  pb stop              stop service
  pb restart           restart service
  pb logs [N]          tail log file   (requires LOG_FILE)
EOF

if [[ -n "$_modules" ]]; then
  echo ""
  echo "Modules:"
  printf "%s" "$_modules"
fi

cat <<EOF

Config (.pb in project root):
  PROJECT_ROOT, WORK_DIR, SERVICE_NAME, SERVICE_MANAGER, LOG_FILE
  Run 'pb env' to see resolved values.
EOF
