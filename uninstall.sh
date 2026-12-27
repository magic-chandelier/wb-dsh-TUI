#!/bin/bash
set -euo pipefail
MODE=user; PURGE=0
for arg in "$@"; do case "$arg" in --user) MODE=user;; --system) MODE=system;; --purge-runtime) PURGE=1;; -h|--help) echo 'Usage: uninstall.sh [--user|--system] [--purge-runtime]'; exit 0;; *) echo "Unknown option: $arg" >&2; exit 2;; esac; done
SCRIPTS=$(cd -- "$(dirname -- "$0")" && pwd -P)/plugin/scripts
source "$SCRIPTS/common.sh"
if [[ "$MODE" = system ]]; then [[ $(id -u) = 0 ]] || exit 1; ROOT=/usr/local/share/workbench/plugins; else ROOT="$HOME/.local/share/workbench/plugins"; fi
DEST="$ROOT/dsh-tui"; PLUGLOCK="$ROOT/.dsh-tui-plugin.lock"; PLUGBACKUP="$ROOT/.dsh-tui-plugin.previous"
if [[ -d "$ROOT" ]]; then
  [[ ! -L "$PLUGLOCK" && ! -L "$PLUGBACKUP" ]] || exit 1
  exec 8>"$PLUGLOCK"; flock -n 8 || { echo 'Plugin installation is busy.'; exit 1; }
fi
state_lock -x
if [[ -L "$DEST" ]]; then rm -- "$DEST"; elif [[ -d "$DEST" ]]; then rm -rf --one-file-system -- "$DEST"; fi
[[ ! -d "$PLUGBACKUP" ]] || rm -rf --one-file-system -- "$PLUGBACKUP"
if [[ "$PURGE" = 1 ]]; then
  rm -rf --one-file-system -- "$RUNTIME" "$BACKUP"
  rm -f -- "$STATE/dsh-tui-runtime-1.0.2.lock.json"
  echo 'Removed managed runtime and old adapter lockfile for the current user.'
fi
printf 'Removed Workbench plugin: %s\nPreserved DSH/TUI credentials, profiles, sessions and global packages.\n' "$DEST"
