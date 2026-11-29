# dsh-TUI for Workbench

Standalone Workbench Applications adapter for upstream [dsh-TUI](https://github.com/ccch1mneyyy/dsh-TUI).

Open `Applications → dsh-TUI` in Workbench to launch the full-screen TUI through Workbench's terminal/TTY hand-off. On first launch, the adapter installs the pinned DSH, dsh-TUI, and pnpm runtime packages. It does not patch Workbench Core.

- Adapter: `1.0.5`
- Workbench: `v0.16.1`, Plugin API `1`
- Node.js: `>=24.9.0`
- Runtime packages: DSH `0.2.2-rc.5`, dsh-TUI `0.20.2`, pnpm `11.21.0`

The adapter uses the host user's npm configuration and registry. First launch may download transitive npm dependencies; upstream DSH Profile initialization may perform additional downloads.

See the project repository's `README.md` for installation, update, uninstall, configuration, tests, and troubleshooting. The Workbench Source License 1.0 text is included as `LICENSE`; third-party notices are in `THIRD_PARTY_NOTICES.md` and `LICENSES/`.
