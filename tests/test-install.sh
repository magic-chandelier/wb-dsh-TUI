#!/bin/sh
set -eu
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT HUP INT TERM
HOME="$TMP/home"; export HOME
unset XDG_DATA_HOME
mkdir -p "$HOME"

bash "$ROOT/install.sh" --user
PLUGIN="$HOME/.local/share/workbench/plugins/dsh-tui"
[ -f "$PLUGIN/plugin.wbp" ]
[ -x "$PLUGIN/bin/dsh-tui" ]
[ -x "$PLUGIN/scripts/install-runtime.sh" ]
[ -f "$PLUGIN/LICENSE" ]
[ -f "$PLUGIN/THIRD_PARTY_NOTICES.md" ]

# Refuse accidental replacement; --force updates only the adapter.
if bash "$ROOT/install.sh" --user >/dev/null 2>&1; then
    echo 'installer unexpectedly replaced an existing plugin without --force' >&2
    exit 1
fi
bash "$ROOT/install.sh" --user --force

# The Workbench adapter uninstall must not delete the separate runtime.
RUNTIME="$HOME/.local/share/workbench/dsh-tui-runtime"
mkdir -p "$RUNTIME"
printf 'keep\n' > "$RUNTIME/sentinel"
bash "$ROOT/uninstall.sh" --user
[ ! -e "$PLUGIN" ]
[ -f "$RUNTIME/sentinel" ]
# Repeat installation/update/uninstall with a relocated data directory.
STATE="$HOME/.local/share/workbench"
mv "$STATE" "$TMP/relocated"
ln -s "$TMP/relocated" "$STATE"
bash "$ROOT/install.sh" --user
[ -f "$TMP/relocated/plugins/dsh-tui/plugin.wbp" ]
bash "$ROOT/install.sh" --user --force
bash "$ROOT/uninstall.sh" --user
[ -L "$STATE" ]
[ -f "$RUNTIME/sentinel" ]
[ ! -e "$PLUGIN" ]
echo 'DSH-TUI WORKBENCH INSTALL/UNINSTALL PASS' 
