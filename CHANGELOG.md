# Changelog

## 1.0.5

- Integrates upstream dsh-TUI as a standalone Workbench Applications entry.
- Uses the Workbench terminal/TTY hand-off for mouse launch and return to Workbench.
- Pins direct runtime packages to DSH `0.2.2-rc.5`, dsh-TUI `0.20.2`, and pnpm `11.21.0`.
- Installs missing runtime dependencies into a Workbench-managed per-user runtime.
- Respects the host user's npm registry, `.npmrc`, proxy, TLS and lifecycle-script configuration.
- Supports Workbench data-directory symlinks and preserves DSH user data on adapter uninstall.
