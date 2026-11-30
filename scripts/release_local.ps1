param(
    [string]$InstallDir = "F:\Codefield\CodeField_CS2\qt\tools_bin",
    [string]$QtRoot = "F:\Application\qt6\6.11.0\msvc2022_64",
    [string]$QtToolsRoot = "F:\Application\qt6\Tools",
    [string]$VcVars = "D:\CS_editor\VS2022\Visual_Studio_Community\VC\Auxiliary\Build\vcvars64.bat",
    [switch]$DeployFull,
    [switch]$KeepBuild
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$BuildDir = Join-Path $RepoRoot "build\release-local"

Write-Host "==> [1/4] 编译 Release 目标并运行单元测试..." -ForegroundColor Cyan
$cmdLine = "set `"PATH=$QtToolsRoot\CMake_64\bin;$QtToolsRoot\Ninja;$QtRoot\bin;%PATH%`" && " +
           "call `"$VcVars`" && " +
           "cmake -S `"$RepoRoot`" -B `"$BuildDir`" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_COMPILER=cl.exe -DCMAKE_PREFIX_PATH=`"$QtRoot`" && " +
           "cmake --build `"$BuildDir`" && " +
           "ctest --test-dir `"$BuildDir`" --output-on-failure"

cmd /c $cmdLine
if ($LASTEXITCODE -ne 0) {
    throw "构建或单元测试失败，已中止导出。"
}

Write-Host "==> [2/4] 导出 EXE 到仓库外目录: $InstallDir" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
& "$QtToolsRoot\CMake_64\bin\cmake.exe" --install $BuildDir --prefix $InstallDir
if ($LASTEXITCODE -ne 0) {
    throw "cmake --install 失败。"
}

# 生成免污染全局 PATH 的启动器（若未将 Qt bin 加入系统 PATH 也可直接双击）
@"
@echo off
set "PATH=$QtRoot\bin;%PATH%"
start "" "%~dp0SrtRenamer.exe"
"@ | Set-Content -Encoding ASCII (Join-Path $InstallDir "launch_SrtRenamer.bat")

@"
@echo off
set "PATH=$QtRoot\bin;%PATH%"
start "" "%~dp0SrtRenamerQml.exe"
"@ | Set-Content -Encoding ASCII (Join-Path $InstallDir "launch_SrtRenamerQml.bat")

@"
@echo off
set "PATH=$QtRoot\bin;%PATH%"
"%~dp0edge_daemon.exe" %*
"@ | Set-Content -Encoding ASCII (Join-Path $InstallDir "launch_edge_daemon.bat")

@"
@echo off
set "PATH=$QtRoot\bin;%PATH%"
start "" "%~dp0EdgeConsole.exe" --launch-daemon %*
"@ | Set-Content -Encoding ASCII (Join-Path $InstallDir "launch_EdgeConsole_Desktop.bat")

@"
@echo off
set "PATH=$QtRoot\bin;%PATH%"
set "QT_QUICK_BACKEND=software"
start "" "%~dp0EdgeConsole.exe" --embedded --software --size 1024x600 --launch-daemon %*
"@ | Set-Content -Encoding ASCII (Join-Path $InstallDir "launch_EdgeConsole_T153Sim.bat")

@"
@echo off
set "PATH=$QtRoot\bin;%PATH%"
start "" "%~dp0TactileQuickGallery.exe" %*
"@ | Set-Content -Encoding ASCII (Join-Path $InstallDir "launch_TactileQuickGallery.bat")

@"
@echo off
set "PATH=$QtRoot\bin;%PATH%"
set "QT_QUICK_BACKEND=software"
start "" "%~dp0TactileQuickGallery.exe" --embedded --software --size 1024x600 %*
"@ | Set-Content -Encoding ASCII (Join-Path $InstallDir "launch_TactileQuickGallery_T153Sim.bat")

if ($DeployFull) {
    Write-Host "==> [3/4] 部署完整 Qt 运行时到 $InstallDir\portable ..." -ForegroundColor Cyan
    $PortableDir = Join-Path $InstallDir "portable"
    Remove-Item -Recurse -Force $PortableDir -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Force -Path $PortableDir | Out-Null
    & "$QtToolsRoot\CMake_64\bin\cmake.exe" --install $BuildDir --prefix $PortableDir
    & "$QtRoot\bin\windeployqt.exe" --release --no-translations --no-opengl-sw --no-system-d3d-compiler (Join-Path $PortableDir "SrtRenamer.exe")
    & "$QtRoot\bin\windeployqt.exe" --release --qmldir (Join-Path $RepoRoot "SrtRenamer\qml_app") --no-translations --no-opengl-sw --no-system-d3d-compiler (Join-Path $PortableDir "SrtRenamerQml.exe")
    & "$QtRoot\bin\windeployqt.exe" --release --no-translations --no-opengl-sw --no-system-d3d-compiler (Join-Path $PortableDir "edge_daemon.exe")
    & "$QtRoot\bin\windeployqt.exe" --release --qmldir (Join-Path $RepoRoot "EdgeConsole\app\qml") --qmldir (Join-Path $RepoRoot "tactile_quick\qml") --no-translations --no-opengl-sw --no-system-d3d-compiler (Join-Path $PortableDir "EdgeConsole.exe")
    & "$QtRoot\bin\windeployqt.exe" --release --qmldir (Join-Path $RepoRoot "tactile_quick\gallery\qml") --qmldir (Join-Path $RepoRoot "tactile_quick\qml") --no-translations --no-opengl-sw --no-system-d3d-compiler (Join-Path $PortableDir "TactileQuickGallery.exe")
} else {
    Write-Host "==> [3/4] 跳过完整 DLL 部署（如需给无 Qt 电脑分发，追加 -DeployFull）" -ForegroundColor DarkGray
}

if (-not $KeepBuild) {
    Write-Host "==> [4/4] 清理仓库内所有被 .gitignore 忽略的构建产物..." -ForegroundColor Cyan
    Push-Location $RepoRoot
    try {
        if (Test-Path (Join-Path $RepoRoot ".git")) {
            git clean -fdX
        } else {
            Remove-Item -Recurse -Force (Join-Path $RepoRoot "build") -ErrorAction SilentlyContinue
        }
    } finally {
        Pop-Location
    }
} else {
    Write-Host "==> [4/4] 已保留 build 目录（-KeepBuild）" -ForegroundColor DarkGray
}

Write-Host "`n完成！已导出的成品位于: $InstallDir" -ForegroundColor Green
Get-ChildItem $InstallDir -File | Select-Object Name, @{N="SizeKB";E={[math]::Round($_.Length/1KB,1)}} | Format-Table -AutoSize
