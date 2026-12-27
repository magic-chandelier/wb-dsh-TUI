# dsh-TUI for Workbench

**A standalone Workbench Applications integration for [dsh-TUI](https://github.com/ccch1mneyyy/dsh-TUI).** Launch the full-screen terminal UI from Workbench with the mouse, using Workbench's existing terminal/TTY hand-off. This adapter does not patch or replace Workbench Core.

[简体中文](#简体中文) · [English](#english)

- **Adapter version:** `1.0.6`
- **Workbench target:** `v0.16.1`, Plugin API `1`
- **DSH:** `@deepseek-ai/dsh@0.4.0-rc.1`
- **dsh-TUI:** `@deepseek-harness-tui/dsh-tui@0.22.0`
- **pnpm:** `12.31.0`
- **Platform:** Linux (tested on Ubuntu 24.04 x86_64)

> This repository contains the Workbench adapter, installer, launcher, and tests. It does **not** vendor the DSH or dsh-TUI upstream source. Those packages are installed into a per-user Workbench runtime on first launch.

## 简体中文

### 项目介绍

`dsh-TUI for Workbench` 将上游 dsh-TUI 作为 Workbench 的独立 **Applications** 应用接入。用户可以在 Workbench 中通过鼠标打开全屏 dsh-TUI；应用运行时使用 Workbench 提供的终端与 TTY 交接机制，退出后返回 Workbench。

本项目是集成适配层，不是 dsh-TUI 的分支，也不修改 Workbench Core。

### 功能

- 在 Workbench 的 `Applications → dsh-TUI` 中启动。
- 使用真实交互式 TTY，支持上游 TUI 的键盘和鼠标交互。
- 首次启动时自动准备 DSH、dsh-TUI 和 pnpm 运行环境。
- 随包固定运行时依赖清单与 `plugin/runtime/package-lock.json`；npm 按锁文件安装，重复安装可复现。
- 尊重宿主机现有的 npm registry、`.npmrc`、代理、TLS 和生命周期脚本配置。
- 复用版本匹配的插件专用运行时；不修改 Workbench Core，不通过 `apt` 或 `sudo` 安装系统软件。
- 默认保留用户现有工作目录；可通过 `WB_DSH_TUI_WORKSPACE` 指定工作目录。

### 环境要求

- Workbench `v0.16.1`，Plugin API `1`。
- Linux 环境；目前在 Ubuntu 24.04 x86_64 上验证。其他发行版和架构尚未逐一验证。
- Bash、`flock`、`readlink` 和常见 GNU/Linux 文件工具。
- Node.js `>=24.9.0` 和 npm。插件不会替用户安装或升级系统 Node.js。
- 首次安装运行时需要能够访问宿主机配置的 npm registry。
- dsh-TUI 需要交互式终端 TTY。

### 安装

从 GitHub 下载仓库 ZIP 并解压，或克隆仓库：

```bash
git clone https://github.com/magic-chandelier/wb-dsh-TUI.git
cd <REPOSITORY>
bash install.sh --user
```

如果已经安装过，使用 `--force` 更新 Workbench 适配器：

```bash
bash install.sh --user --force
```

安装后重新打开 Workbench，选择：

```text
Applications → dsh-TUI
```

首次启动会自动安装以下固定版本及其必要依赖（完整清单与传递依赖解析由 `plugin/runtime/package-lock.json` 固定）：

```text
@deepseek-ai/dsh                 0.4.0-rc.1
@deepseek-harness-tui/dsh-tui    0.22.0
pnpm                             12.31.0
```

插件使用 npm 的正常安装流程，并沿用当前用户的 npm 配置。若中国大陆网络环境访问默认 registry 较慢，可由用户自行配置 npm 镜像或代理；插件不会擅自覆盖这些设置。

### 首次启动与模型配置

首次启动时，上游 dsh-TUI 会显示初始化向导。可以在 `Language and theme` 中选择简体中文，并在账号步骤中登录支持的订阅账号或添加模型提供方/API Key。模型认证、DSH Profile 和会话数据由上游 DSH/dsh-TUI 管理，不属于 Workbench 插件配置。

如果尚未配置可用凭据，TUI 可以启动，但无法发起模型请求。不要将 API Key 提交到 Git 仓库或公开日志中。

### 运行时与数据位置

默认运行时位置：

```text
$XDG_DATA_HOME/workbench/dsh-tui-runtime
```

如果未设置 `XDG_DATA_HOME`，则为：

```text
$HOME/.local/share/workbench/dsh-tui-runtime
```

上游 DSH 的凭据、Profile 和会话数据保留在 DSH 自己的数据目录中。卸载 Workbench 插件不会自动删除这些数据。

### 更新与卸载

更新插件适配器：

```bash
bash install.sh --user --force
```

只卸载 Workbench 插件，保留专用运行时和上游数据：

```bash
bash uninstall.sh --user
```

同时删除插件专用运行时（不会清理 DSH 凭据、Profile、会话或全局 npm 包）：

```bash
bash uninstall.sh --user --purge-runtime
```

### 权限与安全说明

本插件不提供沙箱。DSH、dsh-TUI、Profile 插件和 Agent 工具以启动 Workbench 的操作系统用户权限运行。如果 Workbench 以 `root` 身份运行，上游程序及其 Agent 工具也可能拥有 root 权限。建议使用权限范围合适的普通用户，并在允许 Agent 执行命令前检查其操作。请参阅 [DeepSeek Harness 安全说明](https://github.com/deepseek-ai/deepseek-harness/blob/master/SAFETY.md)。

### 测试

```bash
bash tests/test-install.sh
python3 tests/test-runtime.py
python3 tests/smoke_workbench.py /path/to/wb
bash tests/test-verify.sh
```

- `test-install.sh`：用户级安装、更新、卸载和数据目录符号链接场景。
- `test-runtime.py`：通过本地 mock npm registry 测试 bundled lockfile 的 npm 安装、用户 `.npmrc`、自定义 registry、运行时复用及安装失败保留旧运行时；不下载真实上游包。
- `smoke_workbench.py`：使用模拟 TUI 检查 Workbench 鼠标启动、TTY 交接和退出恢复；需要传入 Workbench 可执行文件路径。
- `test-verify.sh`：动态运行时 manifest、普通库依赖无 bin、profile 与运行时版本不一致拒绝。

维护者在 Ubuntu 24.04 x86_64、Node.js `24.22.3` 环境中验证了 v1.0.6 的安装、运行时校验、Workbench 菜单启动和 TTY 恢复。模型登录、真实模型请求及所有 Linux 发行版/架构并未因此获得完整验收。

### 版本与兼容性

本适配器固定 DSH `0.4.0-rc.1`、dsh-TUI `0.22.0` 和 pnpm `12.31.0`，并提交 `plugin/runtime/package-lock.json` 固定完整运行时依赖。`verify-runtime.cjs` 读取运行时自身的 `package.json` 校验依赖，只对 `dsh`、`dsh-tui`、`pnpm` 检查可执行入口；dsh-TUI 自更新后只要 runtime 与 profile 保持同版本即可继续被 Workbench 识别，若 profile 与 runtime 的 dsh-TUI 版本不一致则拒绝启动并报 `Profile version mismatch`。自动安装仍按随包清单与锁文件固定版本，不自动追踪上游最新版本；升级固定版本时需发布新的适配器版本。

### 许可证与上游声明

本仓库中的 Workbench 集成适配器代码及项目文档使用与 Workbench 仓库相同的 **Workbench Source License 1.0**，完整文本见 [`LICENSE`](LICENSE)。该协议是自定义的 source-available 协议，不是 OSI 认证的开源许可证。公开 GitHub 仓库不代表获得了任意复制、再分发、商业使用或再许可的权利；具体权限以 LICENSE 为准。

DSH、dsh-TUI、pnpm 及其传递依赖是独立第三方软件，不受 Workbench Source License 重新许可，各自保留其原有许可证。详见 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) 和 [`LICENSES/`](LICENSES/)。

本项目与 DeepSeek 或 dsh-TUI 上游维护者没有隶属、赞助或官方背书关系。产品名称和商标归各自权利人所有。

## English

###概述

`dsh-TUI for Workbench` integrates upstream dsh-TUI as a standalone Workbench **Applications** entry. Users can open the full-screen TUI with the mouse. It runs through Workbench's existing terminal and TTY hand-off and returns to Workbench when the child process exits.

This is an integration adapter, not a fork of dsh-TUI. It does not patch or replace Workbench Core.

### Requirements

- Workbench `v0.16.1`, Plugin API `1`.
- Linux. Verified on Ubuntu 24.04 x86_64; other distributions and architectures have not all been tested.
- Bash, `flock`, `readlink`, and common GNU/Linux file utilities.
- Node.js `>=24.9.0` and npm. The adapter does not install or upgrade system Node.js.
- Network access to the npm registry configured by the host for first-time runtime installation.
- An interactive TTY.

### Install

```bash
git clone https://github.com/magic-chandelier/wb-dsh-TUI.git
cd <REPOSITORY>
bash install.sh --user
```

Update an existing adapter:

```bash
bash install.sh --user --force
```

Restart Workbench and open `Applications → dsh-TUI`. On first launch, the adapter installs the pinned DSH, dsh-TUI and pnpm packages plus npm-resolved transitive dependencies. It respects the user's existing npm configuration, registry, proxy, TLS settings and lifecycle-script policy.

### Runtime verification and updates

`verify-runtime.cjs` reads the candidate runtime's own `package.json` (falling back to the bundled manifest only when absent), verifies every declared dependency version, and only requires executable entries for `dsh`, `dsh-tui`, and `pnpm`. When a `~/.dsh/profiles/dsh-tui` profile exists, it also checks that the profile's `dsh-tui` version matches the runtime. The bundled `plugin/runtime/package-lock.json` pins the current dependency set; automatic installation uses only that bundled manifest and lockfile.

### Uninstall

Remove only the Workbench adapter:

```bash
bash uninstall.sh --user
```

Also remove the adapter-managed runtime while preserving DSH credentials, profiles, sessions and global npm packages:

```bash
bash uninstall.sh --user --purge-runtime
```

### License

Workbench-owned adapter code and project documentation in this repository are governed by the same custom **Workbench Source License 1.0** used by the Workbench project. It is source-available, not an OSI-approved open-source license. Read [`LICENSE`](LICENSE) for the exact permissions and restrictions.

Third-party packages are not relicensed by this agreement. See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
