# Third-Party Notices

This repository contains the Workbench integration adapter, installer, launcher, and documentation. It does **not** bundle the source code or installed files of DSH, dsh-TUI, pnpm, Node.js, npm, or the npm transitive dependency tree. The installer downloads the pinned npm packages into the user's Workbench runtime at first launch.

The Workbench Source License 1.0 in the repository root applies only to Workbench-owned adapter material. It does not change or replace the licenses of third-party software.

## Runtime packages

| Package | Version used by this adapter | License | Upstream |
|---|---:|---|---|
| `@deepseek-ai/dsh` | `0.2.2-rc.5` | MIT | <https://github.com/deepseek-ai/deepseek-harness> |
| `@deepseek-harness-tui/dsh-tui` | `0.20.2` | MIT | <https://github.com/ccch1mneyyy/dsh-TUI> |
| `pnpm` | `11.21.0` | MIT | <https://github.com/pnpm/pnpm> |

Copies of the upstream MIT license texts are included in [`LICENSES/`](LICENSES/) for notice convenience. The installed packages remain subject to their own upstream license terms.

## Attribution disclosed by dsh-TUI upstream

The dsh-TUI upstream README acknowledges that its pixel-whale frames and idle behaviours are ported from `dsh-ui-whale` by `lhh010`, which is distributed under BSD-3-Clause. This adapter does not copy those assets itself; they may be present as part of the separately installed upstream dsh-TUI package. The BSD-3-Clause notice is included in `LICENSES/dsh-ui-whale-BSD-3-Clause.txt` for reference.

Upstream source: <https://github.com/lhh010/dsh-ui-whale>

## Transitive npm dependencies

The npm transitive dependency graph is resolved at install time by npm according to the host's npm configuration and the package metadata. This repository does not vendor those packages or commit a complete lockfile for that graph. Each installed package retains its own license and notices in the installed package metadata/files. For an installation-specific inventory, inspect the generated `package-lock.json` under the adapter-managed runtime and the `LICENSE`/`NOTICE` files of the installed packages.

## Host-provided tools

Node.js, npm, Bash, `flock`, and other host utilities are provided by the operating system or host environment; they are not bundled in this repository. Their respective licenses are determined by the host's installed versions and distribution.

## Trademark and affiliation

DeepSeek, DeepSeek Harness, dsh-TUI, Workbench, and other product names are used only to identify compatibility and upstream projects. All trademarks belong to their respective owners. This project is an independent community integration and does not imply sponsorship, certification, or endorsement by DeepSeek or the dsh-TUI maintainers.
