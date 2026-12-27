# dsh-TUI for Workbench

Standalone Workbench Applications adapter for upstream [dsh-TUI](https://github.com/ccch1mneyyy/dsh-TUI).

Open `Applications → dsh-TUI` in Workbench to launch the full-screen TUI through Workbench's terminal/TTY hand-off. On first launch, the adapter installs the pinned DSH, dsh-TUI, and pnpm runtime packages from the bundled manifest and lockfile. It does not patch Workbench Core.

- Adapter: `1.0.6`
- Workbench: `v0.16.1`, Plugin API `1`
- Node.js: `>=24.9.0`
- Runtime packages: DSH `0.4.0-rc.1`, dsh-TUI `0.22.0`, pnpm `12.31.0` (plus the bundled `runtime/package-lock.json`)

The adapter uses the host user's npm configuration and registry. First launch may download transitive npm dependencies; upstream DSH Profile initialization may perform additional downloads.

Runtime verification reads the candidate runtime's own `package.json` and only checks executables for `dsh`, `dsh-tui`, and `pnpm`. When a `~/.dsh/profiles/dsh-tui` profile exists, the adapter also verifies its `dsh-tui` version matches the runtime, so dsh-TUI self-updates that keep runtime and profile aligned remain usable while version drift is rejected.

See the project repository's `README.md` for installation, update, uninstall, configuration, tests, and troubleshooting. The Workbench Source License 1.0 text is included as `LICENSE`; third-party notices are in `THIRD_PARTY_NOTICES.md` and `LICENSES/`.
