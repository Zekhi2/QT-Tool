# Tools Monorepo

个人常用小工具集合（源码仓，构建产物与二进制不入库）。

## 目录结构

- `SrtRenamer/`：C++17 + Qt 6 批量 `.srt` 重命名为 `.txt` 工具（`core/` 共享核心、`widgets_app/` Widgets 版、`qml_app/` QML Material 3 版、`tests/` 单元测试）
- `BiliSubtitleDownloader/`：B 站单视频 / 合集 / 视频列表字幕与音频条件下载脚本（优先级：`原文 > 中文 > 英文 > 日文 > 音频`）
- `scripts/release_local.ps1`：本地一键构建、单测、导出 `.exe` 到仓库外目录并清理构建缓存
- `.github/workflows/release.yml`：推 `v*` 标签自动在 GitHub Actions 编译并发布 Release（同时产出纯 EXE 包与含完整 Qt 运行时包）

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
