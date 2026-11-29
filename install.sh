#!/bin/bash
set -euo pipefail
MODE=user; FORCE=0
for arg in "$@"; do case "$arg" in --user) MODE=user;; --system) MODE=system;; --force) FORCE=1;; -h|--help) echo 'Usage: install.sh [--user|--system] [--force]'; exit 0;; *) echo "Unknown option: $arg" >&2; exit 2;; esac; done
SOURCE=$(cd -- "$(dirname -- "$0")" && pwd -P)/plugin
[[ -f "$SOURCE/plugin.wbp" ]] || { echo 'Plugin source missing' >&2; exit 1; }
if [[ "$MODE" = system ]]; then
  [[ $(id -u) = 0 ]] || { echo '--system requires root'; exit 1; }
  ROOT=/usr/local/share/workbench/plugins
else
  ROOT="${HOME:?}/.local/share/workbench/plugins"
fi
mkdir -p -- "$ROOT"
DEST="$ROOT/dsh-tui"; BACKUP="$ROOT/.dsh-tui-plugin.previous"; LOCK="$ROOT/.dsh-tui-plugin.lock"
for p in "$DEST" "$BACKUP" "$LOCK"; do [[ ! -L "$p" ]] || { echo "Refusing symlink: $p" >&2; exit 1; }; done
[[ ! -e "$DEST" || -d "$DEST" ]] && [[ ! -e "$BACKUP" || -d "$BACKUP" ]] && [[ ! -e "$LOCK" || -f "$LOCK" ]] || exit 1
exec 8>"$LOCK"; flock -n 8 || { echo 'Plugin installation is busy.'; exit 1; }
if [[ ! -e "$DEST" && -d "$BACKUP" ]]; then mv -T -- "$BACKUP" "$DEST"; fi
if [[ -e "$DEST" && "$FORCE" = 0 ]]; then echo 'Already installed. Use --force to update the adapter.' >&2; exit 1; fi
TMP=$(mktemp -d "$ROOT/.dsh-tui-install.XXXXXXXX")
cleanup() { local status=$?; trap - EXIT; [[ ! -d "$TMP" ]] || rm -rf --one-file-system -- "$TMP"; if [[ ! -e "$DEST" && -d "$BACKUP" ]]; then mv -T -- "$BACKUP" "$DEST" || true; fi; exit "$status"; }
trap cleanup EXIT; trap 'exit 130' INT; trap 'exit 143' HUP TERM
cp -R -- "$SOURCE/." "$TMP/"
find "$TMP" -type d -exec chmod 755 {} +
find "$TMP" -type f -exec chmod 644 {} +
chmod 755 "$TMP/bin/dsh-tui" "$TMP/scripts/install-runtime.sh"
[[ ! -d "$BACKUP" ]] || rm -rf --one-file-system -- "$BACKUP"
[[ ! -d "$DEST" ]] || mv -T -- "$DEST" "$BACKUP"
mv -T -- "$TMP" "$DEST"
[[ ! -d "$BACKUP" ]] || rm -rf --one-file-system -- "$BACKUP"
printf 'Installed Workbench application: %s\nOpen Workbench → Applications → dsh-TUI.\nFirst launch automatically installs missing runtime dependencies.\n' "$DEST"
