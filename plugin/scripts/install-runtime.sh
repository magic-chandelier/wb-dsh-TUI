#!/bin/bash
set -euo pipefail
SCRIPTS=$(cd -- "$(dirname -- "$0")" && pwd -P)
source "$SCRIPTS/common.sh"
node_ok || { echo 'Node.js >=24.9 is required.' >&2; exit 1; }
command -v npm >/dev/null || { echo 'npm is required.' >&2; exit 1; }
state_lock -x
recover_previous
if managed_ready; then echo 'Runtime already installed.'; exit 0; fi
# Never delete or replace a runtime path deliberately redirected by its owner.
for p in "$RUNTIME" "$BACKUP"; do
  [[ ! -L "$p" && ( ! -e "$p" || -d "$p" ) ]] || { echo "Cannot replace runtime path: $p" >&2; exit 1; }
done
TMP=$(mktemp -d "$STATE/.dsh-tui-stage.XXXXXXXX")
cleanup() { local status=$?; trap - EXIT; [[ ! -d "$TMP" ]] || rm -rf --one-file-system -- "$TMP"; recover_previous || true; exit "$status"; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
cp -- "$SCRIPTS/../runtime/package.json" "$TMP/package.json"
# An existing lock remains useful on repair. No custom lock validation or registry policy.
if [[ -f "$SCRIPTS/../runtime/package-lock.json" ]]; then
  cp -- "$SCRIPTS/../runtime/package-lock.json" "$TMP/package-lock.json"
elif [[ -f "$RUNTIME/package-lock.json" ]]; then
  cp -- "$RUNTIME/package-lock.json" "$TMP/package-lock.json"
fi
printf 'Installing DSH 0.2.2-rc.5, dsh-TUI 0.20.2, pnpm 11.21.0 and required dependencies...\n'
# Preserve user's npm configuration, registry, proxy, TLS, retry and script settings.
# The temporary cache lives on the same filesystem as the runtime, not the root disk.
(cd -- "$TMP"; npm install --global=false --prefix "$TMP" --cache "$TMP/.npm-cache" --omit=dev --no-audit --no-fund --package-lock=true)
node "$SCRIPTS/verify-runtime.cjs" "$TMP/node_modules" "$TMP/node_modules/.bin"
rm -rf --one-file-system -- "$TMP/.npm-cache"
# Rename only known application-owned paths; do not replace a mounted runtime.
if [[ -d "$BACKUP" ]]; then rm -rf --one-file-system -- "$BACKUP"; fi
if [[ -d "$RUNTIME" ]]; then mv -T -- "$RUNTIME" "$BACKUP"; fi
mv -T -- "$TMP" "$RUNTIME"
if [[ -d "$BACKUP" ]]; then rm -rf --one-file-system -- "$BACKUP"; fi
printf 'Runtime installed: %s\n' "$RUNTIME"
