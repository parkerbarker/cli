# pb — Project design

CLI for a standardized command system in the shell (zsh/bash). Extendable with modules, project-aware, multi-repo and multi-language friendly. Integrates with existing tools (e.g. z, gh).

---

## Goals

- **Standardized entrypoint:** One command (`pb`) with consistent subcommands across machines and repos.
- **Project-aware:** Commands run in the context of “current project” (root + optional work dir).
- **Extensible:** Add behavior via modules (e.g. custom git, GitHub, navigation) without rewriting core.
- **Zero runtime:** No Ruby/Node/Python required; runs wherever bash is available.
- **Shared use:** Usable by you and friends; same repo or install path, same behavior.

---

## Technology choice: Bash

- **Implementation language:** Bash.
- **Why bash:** No extra runtime, natural shell integration (`cd $(pb root)`, env vars, sourcing). Scope is dispatch + project resolution + calling out to tools—doesn’t justify a framework (Cobra/Thor) or rewrite. Keeps cognitive load and change surface small.
- **When bash runs “natively”:** When (1) bash is installed and used to run the script (shebang or `bash pb`), (2) script stays compatible with the installed bash (e.g. Bash 3.2 on macOS), (3) any external commands the script uses (git, gh, etc.) are present. Document required externals per command/module.
- **Future:** If pb grows large and becomes painful to maintain, reassess a structured rewrite (e.g. Thor/Cobra) with a clear migration list; don’t pre-optimize.

---

## Core behavior (from pb.template)

- **Config precedence (low → high):** pb system defaults (built into the install) → per-repo `.pb` → `PROJECT_ROOT` env var. Project files override global defaults; env vars override everything.
- **Project root resolution** (order): `PROJECT_ROOT` env → `.pb` in cwd or parents → `.pb_root` file → `PWD`.
- **Config:** Per-repo `.pb` can set `PROJECT_ROOT`, `WORK_DIR`, `SERVICE_NAME`, `SERVICE_MANAGER`, `LOG_FILE`. Optional `.pb_root` is a single path (project root). Any value not set in a project file falls back to the pb system default.
- **Helpers:** `run_in_project` runs a command in `WORK_DIR`; service helpers for systemctl/launchctl when `SERVICE_NAME` is set.
- **Base commands:** `help`, `env`, `root`, `cd`, `run`, `status`/`start`/`stop`/`restart`, `logs`. (Exact set TBD as we align template and bin/pb.)

---

## Extensibility: Modules

- **Module:** A group of related subcommands (e.g. `pb git ...`, `pb gh ...`).
- **Mechanism:** Subprocess dispatch. `pb <name> [args...]` executes `modules/<name>.sh` with args forwarded. No sourcing — keeps modules isolated with no namespace pollution and easier to test independently.
- **Discovery:** Auto-discovered if `modules/<name>.sh` exists and is executable. Help and completion reflect all discoverable modules.

### Module interface contract

A module script receives the following from pb core before dispatch:

| Env var | Description |
|---|---|
| `PROJECT_ROOT` | Resolved project root |
| `WORK_DIR` | Working directory (may be empty) |
| `SERVICE_NAME` | From `.pb` config, if set |
| `SERVICE_MANAGER` | From `.pb` config, if set |
| `LOG_FILE` | From `.pb` config, if set |
| `PB_MODULE` | Name of the module being invoked |

- **Exit codes:** `0` success, `1` general error, `2` usage error.
- **Help:** Handle `help`, `-h`, or `--help` as first arg and print module usage.
- **Required binaries:** Document any external dependencies in a comment at the top of the module file.

**Module stub:**

```bash
#!/usr/bin/env bash
# modules/example.sh — pb example module
# Requires: <list any external binaries>

set -euo pipefail

cmd=”${1:-help}”
shift || true

case “$cmd” in
  help|-h|--help)
    echo “Usage: pb example <subcommand>”
    ;;
  *)
    echo “Unknown subcommand: $cmd” >&2
    exit 2
    ;;
esac
```

---

## Integration with existing tools

- **z / frecency:** Possible “jump” or “nav” module (e.g. `pb jump`, `pb go`) that wraps or complements `z`.
- **gh:** GitHub module (e.g. `pb pr list`) using repo from `PROJECT_ROOT`; wrap `gh` with project-aware defaults.
- **Others:** Add as needed; document required binaries and any env (e.g. `GH_TOKEN`) in this doc or in-module comments.

---

## Distribution and install

- **Current:** Clone repo (or copy `pb_cli`), ensure `pb` (or symlink) is on PATH; optional `PB_PATH` or similar for repo root. Friends same: clone/copy + PATH.
- **Optional later:** Single-file or tarball install script; Homebrew formula if we want versioned releases.

---

## Folder structure

```
pb-cli/
├── pb                    # Main entrypoint (the dispatcher)
├── project.md
├── README.md
│
├── lib/                  # Sourced helpers (core logic)
│   ├── core.sh           # Project root resolution, env loading
│   ├── service.sh        # systemctl/launchctl helpers
│   └── utils.sh          # Shared utility functions
│
├── commands/             # Built-in subcommands (one file per command)
│   ├── help.sh
│   ├── env.sh
│   ├── root.sh
│   ├── cd.sh
│   ├── run.sh
│   ├── status.sh
│   ├── logs.sh
│   └── ...
│
├── modules/              # Extensible, optional modules
│   ├── git.sh
│   ├── gh.sh
│   └── nav.sh            # z/frecency wrapper
│
├── completions/          # Shell completion scripts
│   ├── pb.bash
│   └── pb.zsh
│
└── tests/                # Test scripts
    ├── test_core.sh
    └── test_modules.sh
```

- `lib/` — sourced by `pb`, never called directly.
- `commands/` — built-ins, always present. `pb` dispatches here first.
- `modules/` — optional/extensible. Drop a `.sh` file here and it's auto-discoverable as `pb <name>`. Dispatched via subprocess (e.g. `pb git` → `modules/git.sh`).
- `completions/` — isolated for optional install (e.g. to `/usr/local/share/zsh/site-functions`).
- `tests/` — flat for now; nest by feature if it grows.

---

## Open questions / to add as we discuss

- Final command set and how much of current `bin/pb` (Rails-specific, sizes, etc.) becomes core vs a “home” or “rails” module.
- Shell completion (bash/zsh).
- Testing approach for core and modules.
