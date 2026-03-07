# pb

A standardized project CLI for the shell. One command (`pb`) with consistent subcommands across machines and repos. Project-aware, zero-runtime, and extensible via modules.

---

## How it works

`pb` resolves a "current project" from wherever you run it, loads config, and dispatches to a built-in command or module.

**Dispatch order:**
1. `commands/<cmd>.sh` — built-in commands (sourced into `pb`)
2. `modules/<cmd>.sh` — optional modules (run as subprocess)
3. Error if neither found

**Project root resolution** (first match wins):
1. `PROJECT_ROOT` env var
2. `.pb` file in current directory or any parent
3. `.pb_root` file in current directory or any parent
4. `$PWD` as fallback

---

## Install

```sh
git clone <repo> ~/tools/pb-cli
ln -s /config/projects/pb-configs/dist/pb /bin/pb   # or anywhere on your PATH
```

For shell completion, source the relevant file in your `.zshrc` / `.bashrc`:

```sh
# zsh — copy to a directory in $fpath
cp completions/pb.zsh /usr/local/share/zsh/site-functions/_pb

# bash
echo "source ~/tools/pb-cli/completions/pb.bash" >> ~/.bashrc
```

**Note on `pb cd`:** Because `pb` runs in a subprocess, it cannot change your shell's working directory. Add this to your shell config instead:

```sh
pcd() { cd "$(pb root)"; }
```

---

## Project config (`.pb`)

Place a `.pb` file at your project root to configure per-repo behaviour. Any value not set falls back to the pb system default.

```sh
# .pb — project config for pb
PROJECT_ROOT=/path/to/repo      # required if pb can't infer it
WORK_DIR=$PROJECT_ROOT/api      # where `pb run` executes (default: PROJECT_ROOT)
SERVICE_NAME=myapp.service      # enables start/stop/restart/status
SERVICE_MANAGER=systemctl       # systemctl (default) or launchctl
LOG_FILE=$PROJECT_ROOT/log/app.log  # enables `pb logs`
```

Alternatively, create a `.pb_root` file containing just the project root path — useful when you don't need any other config.

**Config precedence (low → high):** pb system defaults → `.pb` file → `PROJECT_ROOT` env var

---

## Built-in commands

| Command | Description |
|---|---|
| `pb help` | Show usage and list available modules |
| `pb env` | Show resolved project config |
| `pb root` | Print project root path |
| `pb run <cmd>` | Run a command inside `WORK_DIR` |
| `pb status` | Service status (requires `SERVICE_NAME`) |
| `pb start` | Start service |
| `pb stop` | Stop service |
| `pb restart` | Restart service |
| `pb logs [N]` | Tail log file (default 100 lines, requires `LOG_FILE`) |

---

## Folder structure

```
pb-cli/
├── pb                    # Entrypoint and dispatcher
├── lib/
│   ├── core.sh           # Project root resolution, config loading
│   ├── service.sh        # run_in_project, service_available, service_run
│   └── utils.sh          # Shared utilities
├── commands/             # Built-in subcommands (sourced by pb)
│   ├── help.sh
│   ├── env.sh
│   └── ...
├── modules/              # Optional modules (subprocess dispatch)
│   ├── git.sh
│   ├── gh.sh
│   └── nav.sh
├── completions/
│   ├── pb.bash
│   └── pb.zsh
└── tests/
    ├── test_core.sh
    └── test_modules.sh
```

---

## Extending pb

### Adding a built-in command

Create `commands/<name>.sh`. It is **sourced** by `pb`, so `lib/core.sh` and `lib/service.sh` functions are available directly.

```sh
# commands/build.sh
if [[ $# -eq 0 ]]; then
  echo "Usage: pb build [target]" >&2
  exit 1
fi
run_in_project make "${1:-all}"
```

Then run `pb build` — no registration needed.

### Adding a module

Create an executable `modules/<name>.sh`. It is run as a **subprocess**, so it receives exported env vars (`PROJECT_ROOT`, `WORK_DIR`, `SERVICE_NAME`, `SERVICE_MANAGER`, `LOG_FILE`, `PB_MODULE`) but not lib functions.

Use the following stub as a starting point:

```sh
#!/usr/bin/env bash
# modules/example.sh — pb example module
# Requires: <list any external binaries>

set -euo pipefail

cmd="${1:-help}"
shift || true

case "$cmd" in
  help|-h|--help)
    echo "Usage: pb example <subcommand>"
    ;;
  do-something)
    echo "Running in: $PROJECT_ROOT"
    ;;
  *)
    echo "pb example: unknown subcommand: $cmd" >&2
    exit 2
    ;;
esac
```

Make it executable: `chmod +x modules/example.sh`

The module is immediately available as `pb example` and will appear in `pb help` and shell completions.

**Exit code conventions:** `0` success · `1` general error · `2` usage error

### Modifying core behaviour

- **Root resolution:** `lib/core.sh` — `resolve_project_root()`
- **Service management:** `lib/service.sh` — add a new `case` branch in `service_run()` for additional service managers
- **Shared helpers:** `lib/utils.sh` — source this explicitly in any command or module that needs it

---

## Running tests

```sh
bash tests/test_core.sh
bash tests/test_modules.sh
```

Tests use a minimal hand-rolled harness (no dependencies). Add new test files as `tests/test_<area>.sh`.

---

## External dependencies

| Command / Module | Requires |
|---|---|
| `pb status/start/stop/restart` | `systemctl` or `launchctl` (set `SERVICE_MANAGER`) |
| `pb logs` | `tail` (standard on all targets) |
| `modules/git.sh` | `git` |
| `modules/gh.sh` | `gh`, optionally `GH_TOKEN` |
| `modules/nav.sh` | `z` or compatible frecency tool |

Document any new dependencies in the module file header and in this table.
