#!/usr/bin/env bash
# modules/open.sh — pb open module
# Opens the current project in various ways via an interactive menu.
#
# Options:
#   finder    Open project folder in Finder / file manager
#   editor    Open project in $EDITOR
#   github    Open GitHub repo page in browser

set -euo pipefail

# ── terminal helpers ──────────────────────────────────────────────────────────

# Interactive menu — all UI goes to stderr; prints selected 0-based index to stdout.
# Usage: idx=$(_pbopen_menu "Label A" "Label B" ...)
# Returns -1 if cancelled.
_pbopen_menu() {
  local clear_above=0
  if [[ "${1:-}" == "--clear-above" ]]; then
    clear_above="$2"; shift 2
  fi
  local -a opts=("$@")
  local n=${#opts[@]}
  local sel=0

  # Require a real terminal on stdin
  if ! [[ -t 0 && -t 2 ]]; then
    printf '0\n'
    return 0
  fi

  local old_stty
  old_stty=$(stty -g 2>/dev/null) || { printf '0\n'; return 0; }

  _draw() {
    local i tag rest
    for ((i=0; i<n; i++)); do
      tag="${opts[$i]%%   *}"
      rest="${opts[$i]#*   }"
      printf '\r\033[K' >&2
      if [[ $i -eq $sel ]]; then
        printf "  \033[7m  %d)  \033[1m%-8s\033[22m%s \033[0m\n" $((i+1)) "$tag" "$rest" >&2
      else
        printf "      %d)  \033[1m%-8s\033[0m%s\n" $((i+1)) "$tag" "$rest" >&2
      fi
    done
    # move cursor back to top of menu
    printf '\033[%dA' "$n" >&2
  }

  # Restore terminal on Ctrl-C
  trap 'stty "$old_stty" 2>/dev/null; printf "\033[%dB\n" "$n" >&2; printf -- "-1\n"; trap - INT; return 130' INT

  stty -icanon -echo min 1 time 0 2>/dev/null
  _draw

  local result=0
  while true; do
    # Read key inline — avoids command substitution subshell which strips \n
    local k seq
    IFS= read -rsn1 k
    if [[ "$k" == $'\x1b' ]]; then
      IFS= read -rsn2 -t 0.1 seq 2>/dev/null || true
      k="${k}${seq}"
    fi
    case "$k" in
      $'\t'|$'\x1b[B')        # Tab / Down arrow
        sel=$(( (sel + 1) % n )); _draw ;;
      $'\x1b[A')               # Up arrow
        sel=$(( (sel - 1 + n) % n )); _draw ;;
      ""|$'\n'|$'\r')          # Enter (\n stripped by subshell, \r in raw mode)
        result=$sel; break ;;
      [1-9])                   # Number key — jump and confirm if in range
        local idx=$(( k - 1 ))
        if (( idx < n )); then result=$idx; break; fi ;;
      q|Q|$'\x03'|$'\x04')    # q / Ctrl-C / Ctrl-D
        result=-1; break ;;
    esac
  done

  trap - INT
  stty "$old_stty" 2>/dev/null

  # Cursor is at top of first option line; move up into the header then clear to end of screen
  if (( clear_above > 0 )); then
    printf '\033[%dA' "$clear_above" >&2
  fi
  printf '\r\033[J' >&2

  printf '%d\n' "$result"
}

# ── open actions ──────────────────────────────────────────────────────────────

_pbopen_finder() {
  local dir="${PROJECT_ROOT:-$PWD}"
  if [[ "$(uname)" == "Darwin" ]]; then
    open "$dir"
  else
    xdg-open "$dir" 2>/dev/null || {
      echo "pb open: no file manager found (tried xdg-open)" >&2
      exit 1
    }
  fi
}

_pbopen_editor() {
  local dir="${PROJECT_ROOT:-$PWD}"
  local ed="${EDITOR:-}"
  if [[ -z "$ed" ]]; then
    echo "pb open: \$EDITOR is not set" >&2
    exit 1
  fi
  "$ed" "$dir"
}

_pbopen_url() {
  local url="$1"
  if [[ "$(uname)" == "Darwin" ]]; then
    open "$url"; return
  fi
  # Try openers in order of preference
  for opener in \
    "${BROWSER:-}" \
    xdg-open \
    firefox \
    chromium \
    chromium-browser \
    google-chrome \
    brave-browser \
    sensible-browser
  do
    [[ -z "$opener" ]] && continue
    if command -v "$opener" &>/dev/null; then
      "$opener" "$url" &>/dev/null &
      disown 2>/dev/null || true
      return
    fi
  done
  # No browser found — print as OSC 8 clickable hyperlink (works in most modern terminals)
  printf 'Open in browser: \033]8;;%s\007%s\033]8;;\007\n' "$url" "$url"
}

_pbopen_github() {
  local dir="${PROJECT_ROOT:-$PWD}"
  local remote_url
  remote_url=$(git -C "$dir" remote get-url origin 2>/dev/null) || {
    echo "pb open: no git remote 'origin' found in $dir" >&2
    exit 1
  }

  local web_url
  # git@github.com:user/repo.git  →  https://github.com/user/repo
  if [[ "$remote_url" =~ ^git@([^:]+):(.+?)(\.git)?$ ]]; then
    web_url="https://${BASH_REMATCH[1]}/${BASH_REMATCH[2]}"
  elif [[ "$remote_url" =~ ^https?:// ]]; then
    web_url="${remote_url%.git}"
  else
    web_url="$remote_url"
  fi

  _pbopen_url "$web_url"
}

# ── dispatch ──────────────────────────────────────────────────────────────────

cmd="${1:-menu}"
shift || true

case "$cmd" in
  help|-h|--help)
    cat <<EOF
Usage: pb open [option]

Open the current project in various ways.

Options (interactive menu if not specified):
  finder     Open project folder in Finder / file manager
  editor     Open project folder in \$EDITOR
  github     Open GitHub repo page in browser

Interactive controls:
  Tab / ↓    Next option
  ↑          Previous option
  1–3        Jump to option and confirm
  Enter      Confirm selection
  q / Ctrl-C Cancel

Examples:
  pb open            # interactive menu
  pb open finder
  pb open editor
  pb open github
EOF
    ;;

  menu)
    printf '\nOpen \033[1m%s\033[0m\n\n' "${PROJECT_ROOT:-$PWD}" >&2
    idx=$(_pbopen_menu --clear-above 3 \
      "finder   Finder / file manager" \
      "editor   ${EDITOR:-\$EDITOR not set}" \
      "github   GitHub repo page")
    case "$idx" in
      0)  _pbopen_finder ;;
      1)  _pbopen_editor ;;
      2)  _pbopen_github ;;
      -1) printf 'Cancelled.\n' >&2 ;;
    esac
    ;;

  finder|1) _pbopen_finder ;;
  editor|2) _pbopen_editor ;;
  github|3) _pbopen_github ;;

  *)
    echo "pb open: unknown option: $cmd" >&2
    echo "Run 'pb open help' for usage." >&2
    exit 2
    ;;
esac
