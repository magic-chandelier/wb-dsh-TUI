# Workbench runtime paths; follow user-configured data-directory symlinks.
: "${HOME:?HOME is required}"
STATE="${XDG_DATA_HOME:-$HOME/.local/share}/workbench"
set_state_paths() {
  STATE="$1"
  RUNTIME="$STATE/dsh-tui-runtime"
  BACKUP="$STATE/.dsh-tui-runtime.previous"
  LOCK="$STATE/.dsh-tui-runtime.lock"
}
set_state_paths "$STATE"
node_ok() { command -v node >/dev/null && node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>24||(a===24&&b>=9)?0:1)' >/dev/null 2>&1; }
state_lock() {
  mkdir -p -- "$STATE" || return 1
  local actual
  actual=$(cd -- "$STATE" && pwd -P) || return 1
  [[ "$actual" != / ]] || return 1
  set_state_paths "$actual"
  # Never open an arbitrary lock symlink or replace an unrelated file.
  [[ ! -L "$LOCK" && ( ! -e "$LOCK" || -f "$LOCK" ) ]] || { echo 'Invalid runtime lock file' >&2; return 1; }
  exec 9>>"$LOCK" || return 1
  flock "$1" 9 || return 1
}
recover_previous() {
  if [[ ! -e "$RUNTIME" && ! -L "$RUNTIME" && -d "$BACKUP" && ! -L "$BACKUP" ]]; then mv -T -- "$BACKUP" "$RUNTIME"; fi
}
managed_ready() { [[ -d "$RUNTIME" ]] && node "$SCRIPTS/verify-runtime.cjs" "$RUNTIME/node_modules" "$RUNTIME/node_modules/.bin" >/dev/null 2>&1; }
global_ready() {
  command -v npm >/dev/null || return 1
  local modules prefix
  modules=$(npm root -g 2>/dev/null) || return 1
  prefix=$(npm prefix -g 2>/dev/null) || return 1
  GLOBAL_BIN="$prefix/bin"
  node "$SCRIPTS/verify-runtime.cjs" "$modules" "$GLOBAL_BIN" >/dev/null 2>&1
}
