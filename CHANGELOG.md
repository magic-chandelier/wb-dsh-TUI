# Changelog

## 1.0.6

- Updates the bundled runtime manifest to DSH `0.4.0-rc.1`, dsh-TUI `0.22.0`, and pnpm `12.31.0`, with a committed `plugin/runtime/package-lock.json`.
- Verifies a candidate runtime against its own `package.json`, so dsh-TUI self-updates remain usable without an adapter version bump.
- Only requires executable entry points for `dsh`, `dsh-tui`, and `pnpm`; library dependencies without bins no longer fail validation.
- Detects dsh-TUI profile/runtime version drift and refuses to launch a mismatched runtime.
- Avoids mixing an existing runtime lockfile with the bundled manifest.
- Adds `tests/test-verify.sh` and updates runtime/smoke tests for the bundled lockfile.

## 1.0.5

- Integrates upstream dsh-TUI as a standalone Workbench Applications entry.
- Uses the Workbench terminal/TTY hand-off for mouse launch and return to Workbench.
- Pins direct runtime packages to DSH `0.2.2-rc.5`, dsh-TUI `0.20.2`, and pnpm `11.21.0`.
- Installs missing runtime dependencies into a Workbench-managed per-user runtime.
- Respects the host user's npm registry, `.npmrc`, proxy, TLS and lifecycle-script configuration.
- Supports Workbench data-directory symlinks and preserves DSH user data on adapter uninstall.
