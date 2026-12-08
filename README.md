# Tools Monorepo

个人常用小工具集合（源码仓，构建产物与二进制不入库）。

## 目录结构

- `tactile_quick/`：个人轻量 QML 组件库（URI `TactileQuick`，60 个 Qt 6.5+ 兼容、零 Shader 组件，对齐 Telegram WebK 动效与交互体系，支持 `QT_QUICK_BACKEND=software`；含独立展示台 `TactileQuickGallery`、QML 加载测试 `TactileQuickQmlTests` 与交互行为测试 `TactileQuickInteractionTests`）
- `EdgeConsole/`：工业边缘设备 HMI 监控与调试终端（双进程架构：`edge_daemon` L3 无 GUI 守护进程 + `EdgeConsole` L4 QML 客户端，基于 `QLocalServer`/`QLocalSocket` NDJSON IPC，支持桌面与全志 T153 软件渲染触控模拟、Linux SocketCAN/`termios` UART 硬件总线自动回退及运行时 `--font-file` 字体加载）
- `SrtRenamer/`：C++17 + Qt 6 批量 `.srt` 重命名为 `.txt` 工具（`core/` 共享核心、`widgets_app/` Widgets 版、`qml_app/` QML Material 3 版、`tests/` 单元测试）
- `BiliSubtitleDownloader/`：B 站单视频 / 合集 / 视频列表字幕与音频条件下载脚本（优先级：`原文 > 中文 > 英文 > 日文 > 音频`）
- `cmake/toolchains/t153-linux-armhf.cmake`：全志 T153（四核 Cortex-A7 ARMv7-A hard-float）CMake 交叉编译工具链
- `scripts/release_local.ps1`：本地一键构建、单测、导出 `.exe` 到仓库外目录并清理构建缓存
- `scripts/run_linux_embedded.sh`：嵌入式 Linux / 全志 T153 启动与 1 Hz 内存/CPU 采样包装脚本（详见 [docs/embedded_linux_t153.md](docs/embedded_linux_t153.md)）
- `.github/workflows/release.yml`：PR / `v*` 标签双平台（Windows MSVC + Ubuntu Qt 6.8 LTS）自动构建、单测与 Release 发布

## 常用命令

```powershell
# 方案 1：单独把已编译的 build 导出到仓库外目录
cmake --install build --prefix F:\Codefield\CodeField_CS2\qt\tools_bin

# 方案 2：一键构建 + 单测 + 导出 EXE + 自动 git clean -fdX 清空仓库
.\scripts\release_local.ps1

# 方案 2（同时产出含完整 Qt 运行时的便携目录）
.\scripts\release_local.ps1 -DeployFull

# 方案 3：推送版本号标签触发 GitHub Actions 自动编译发布 Release
git tag v1.0.0
git push origin v1.0.0
```
