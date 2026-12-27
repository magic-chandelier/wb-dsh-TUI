#!/bin/sh
set -eu
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)"
VERIFY="$ROOT/plugin/scripts/verify-runtime.cjs"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT HUP INT TERM

# Build a runtime whose own manifest is newer than the plugin's bundled manifest.
RUNTIME="$TMP/runtime"
BIN="$TMP/bin"
mkdir -p "$RUNTIME" "$BIN" "$TMP/home/.dsh/profiles/dsh-tui/node_modules/@deepseek-harness-tui/dsh-tui"
cat > "$RUNTIME/package.json" <<'EOF'
{
  "name": "workbench-dsh-tui-runtime",
  "version": "1.0.2",
  "private": true,
  "dependencies": {
    "@deepseek-ai/dsh": "9.9.9-test",
    "@deepseek-ai/dsh-library-only": "9.9.9-test",
    "@deepseek-harness-tui/dsh-tui": "9.9.9-test",
    "pnpm": "9.9.9-test"
  }
}
EOF
mkdir -p "$RUNTIME/node_modules/@deepseek-ai/dsh" "$RUNTIME/node_modules/@deepseek-ai/dsh-library-only" "$RUNTIME/node_modules/@deepseek-harness-tui/dsh-tui" "$RUNTIME/node_modules/pnpm"
printf '{"name":"@deepseek-ai/dsh","version":"9.9.9-test"}\n' > "$RUNTIME/node_modules/@deepseek-ai/dsh/package.json"
printf '{"name":"@deepseek-ai/dsh-library-only","version":"9.9.9-test"}\n' > "$RUNTIME/node_modules/@deepseek-ai/dsh-library-only/package.json"
printf '{"name":"@deepseek-harness-tui/dsh-tui","version":"9.9.9-test"}\n' > "$RUNTIME/node_modules/@deepseek-harness-tui/dsh-tui/package.json"
printf '{"name":"pnpm","version":"9.9.9-test"}\n' > "$RUNTIME/node_modules/pnpm/package.json"
for b in dsh dsh-tui pnpm; do printf '#!/bin/sh\nexit 0\n' > "$BIN/$b"; chmod 755 "$BIN/$b"; done
printf '{"name":"@deepseek-harness-tui/dsh-tui","version":"9.9.9-test"}\n' > "$TMP/home/.dsh/profiles/dsh-tui/node_modules/@deepseek-harness-tui/dsh-tui/package.json"

# Dynamic runtime manifest: newer runtime passes without updating the plugin.
HOME="$TMP/home" DSH_HOME="$TMP/home/.dsh" node "$VERIFY" "$RUNTIME/node_modules" "$BIN" >/dev/null
# A library-only dependency has no executable entry and must not fail validation.
if [ -e "$BIN/dsh-library-only" ]; then echo 'unexpected library bin' >&2; exit 1; fi

# Profile/runtime version drift must be rejected.
printf '{"name":"@deepseek-harness-tui/dsh-tui","version":"10.0.0-test"}\n' > "$TMP/home/.dsh/profiles/dsh-tui/node_modules/@deepseek-harness-tui/dsh-tui/package.json"
if HOME="$TMP/home" DSH_HOME="$TMP/home/.dsh" node "$VERIFY" "$RUNTIME/node_modules" "$BIN" >/dev/null 2>&1; then
  echo 'profile mismatch was not rejected' >&2
  exit 1
fi

# Profile absent: runtime validation still works.
HOME="$TMP/no-profile-home" DSH_HOME="$TMP/no-profile-home/.dsh" node "$VERIFY" "$RUNTIME/node_modules" "$BIN" >/dev/null
echo 'DYNAMIC RUNTIME VERIFY + LIBRARY DEP + PROFILE MISMATCH PASS'
