# completions/pb.bash — bash completion for pb
# Install: source this file in your .bashrc, or copy to /etc/bash_completion.d/pb

_pb_complete() {
  local cur="${COMP_WORDS[COMP_CWORD]}"
  local commands="help env root run status start stop restart logs"

  # Add discovered modules
  local pb_dir
  pb_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  if [[ -d "$pb_dir/modules" ]]; then
    for f in "$pb_dir/modules"/*.sh; do
      [[ -x "$f" ]] || continue
      commands+=" $(basename "$f" .sh)"
    done
  fi

  # shellcheck disable=SC2207
  COMPREPLY=( $(compgen -W "$commands" -- "$cur") )
}

complete -F _pb_complete pb
