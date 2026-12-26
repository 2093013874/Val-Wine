# Val-Wine

**Val-Wine** 是一款面向 Apple Silicon（M 系列芯片）macOS 的原生 SwiftUI 启动器，用于在独立容器环境中安装与启动《无畏契约（VALORANT 国服）》官方启动器与游戏客户端。

> 本仓库仅包含原生 macOS 启动器源码（编译后约 2MB），不捆绑也不分发任何游戏客户端文件。

---

## 主要功能

- **原生轻量界面**：纯 SwiftUI 构建，零第三方依赖，独立管理位于 `~/Library/Application Support/Val-Wine/` 的容器与配置目录。
- **云端运行时自动管理与热更新**：
  - 首次打开可一键从云端（`https://dl.yuxi0625.top`）下载并自动解压运行时环境（使用 macOS 原生 `/usr/bin/tar`，无需额外安装解压工具）；
  - 后续更新自动对比本地文件 SHA-256，支持仅下载变动文件的文件级热更新，并在更新前后完整保留已下载的游戏本体与个人配置；
  - 支持启动器本体与云端运行时的版本检查、更新日志展示、完整性校验及一键自动更新重启。
- **开箱即用**：
  - 支持将官网下载的 Windows 安装包（`.exe`）直接拖入窗口自动初始化容器并拉起安装向导；
  - 顶部「容器」菜单支持切换 `4:3 拉伸`、`Metal HUD`、打开容器/配置/日志目录及手动检查运行时更新；
  - 退出游戏或关闭启动器时自动安全清理当前独立容器内的残留进程。

---

## 系统要求

- **芯片**：Apple Silicon（M1 / M2 / M3 / M4 系列 Mac）
- **系统**：macOS 14.0 (Sonoma) 及以上
- **编译环境（仅自行从源码编译时需要）**：Xcode 15+ 或 Swift 5.10+ Command Line Tools

---

## 使用方法

### 方式一：下载预编译版本
1. 前往本仓库 [Releases](https://github.com/yxyyds666/Val-Wine/releases) 下载最新 `Val-Wine.app`；
2. 首次打开若 macOS 提示无法验证开发者，可在「系统设置 -> 隐私与安全性」中选择「仍要打开」；
3. 打开后按引导下载运行时环境，再拖入从《无畏契约》官网下载的 Windows 官方安装器即可完成安装与启动。

### 方式二：从源码编译打包
```bash
git clone git@github.com:yxyyds666/Val-Wine.git
cd Val-Wine
./build_app.sh --output ./Val-Wine.app
open ./Val-Wine.app
```

> 可选参数：
> - `./build_app.sh --background ./poster.png`：为启动器嵌入自定义背景图；
> - `./build_app.sh --embed-runtime /path/to/runtime`：制作离线内置运行时版本（默认留空，走云端自动下载与更新）；
> - 也可通过环境变量 `VAL_WINE_RUNTIME=/path/to/runtime` 指定自定义本地运行时目录。

---

## 本地目录结构

```text
~/Library/Application Support/Val-Wine/
├── runtime/          # 云端托管并支持热更新的运行时目录
├── prefix/           # 独立容器系统目录（C: 盘）
├── games/            # 独立游戏目录（映射为容器 D: 盘，更新时全程保留）
├── config/           # 启动器与图形配置文件
├── cache/            # 着色器与临时下载缓存
└── logs/             # 运行日志
```

---

## 致谢与开源许可

感谢以下优秀开源项目的长期贡献与支持（各组件均遵循其原有开源许可协议）：

- **[Wine](https://www.winehq.org/)**（LGPL-2.1-or-later）
- **[DXMT](https://github.com/3Shain/dxmt)**（LGPL-2.1-or-later）
- **[cross86](https://github.com/asLody/cross86)**（MIT / Apache-2.0）
- **[Endfield_FineWine](https://github.com/FineWineProject/Endfield_FineWine)**（MIT / LGPL-2.1-or-later）
- **[MoltenVK](https://github.com/KhronosGroup/MoltenVK)**（Apache-2.0）

---

## 协议与免责声明

- 本启动器源码采用 [MIT License](./LICENSE) 开源；
- 本项目为独立开源工具，与 Riot Games、腾讯游戏无任何官方关联，不提供游戏文件下载，请始终通过《无畏契约》官方网站获取正版客户端。
