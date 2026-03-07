#compdef pb
# completions/pb.zsh — zsh completion for pb
# Install: copy to a directory in your $fpath (e.g. /usr/local/share/zsh/site-functions/)

_pb() {
  local pb_dir="${PB_PATH:-$(cd "$(dirname "${(%):-%x}")/.." && pwd)}"

  local -a commands
  commands=(
    'help:show usage'
    'env:show resolved project config'
    'root:print project root'
    'run:run a command inside WORK_DIR'
    'status:service status'
    'start:start service'
    'stop:stop service'
    'restart:restart service'
    'logs:tail log file'
  )

  # Add discovered modules
  if [[ -d "$pb_dir/modules" ]]; then
    for f in "$pb_dir/modules"/*.sh; do
      [[ -x "$f" ]] || continue
      local name
      name="$(basename "$f" .sh)"
      commands+=("$name:pb $name module")
    done
  fi

  _describe 'pb commands' commands
}
