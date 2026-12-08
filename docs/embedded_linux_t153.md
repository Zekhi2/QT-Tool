# Allwinner T153 Embedded Linux Bring-Up Runbook

`EdgeConsole` (`L4` QML HMI) and `edge_daemon` (`L3` non-GUI daemon) support Allwinner T153 (Quad ARM Cortex-A7 `armv7-a`, optional RISC-V E907 co-processor) running Embedded Linux (`linuxfb`, `eglfs`, or `wayland`).

All pre-hardware code paths (`QT_QUICK_BACKEND=software`, Qt 6.5+ zero-shader QML, runtime `--font-file` loading, Linux SocketCAN + `termios` UART auto-fallback, and CMake cross-compilation toolchain) are verified on x64 CI. The checklist below covers final target-board bring-up once hardware is attached.

---

## 1. Cross-Compilation (ARMv7-A hard-float)

Toolchain file: `cmake/toolchains/t153-linux-armhf.cmake` (`-march=armv7-a -mtune=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard`, defaults `EDGE_TARGET_EMBEDDED=ON`).

```bash
export T153_SYSROOT=/opt/t153-sdk/sysroot
export QT_HOST_PATH=/opt/Qt/6.8.3/gcc_64
export T153_QT_TARGET_PREFIX=/opt/t153-sdk/qt6-armhf
export T153_TOOLCHAIN_PREFIX=arm-linux-gnueabihf-

cmake -S . -B build-t153 -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_TOOLCHAIN_FILE=cmake/toolchains/t153-linux-armhf.cmake \
  -DT153_SYSROOT="${T153_SYSROOT}" \
  -DQT_HOST_PATH="${QT_HOST_PATH}" \
  -DT153_QT_TARGET_PREFIX="${T153_QT_TARGET_PREFIX}"

cmake --build build-t153
cmake --install build-t153 --prefix dist/t153-bin
```

If Qt cross-compiled target libraries already live inside `${T153_SYSROOT}/usr`, omit `T153_QT_TARGET_PREFIX`.

---

## 2. Offline CJK & Monospace Font Deployment

Minimal BusyBox / Buildroot rootfs images typically lack `Microsoft YaHei UI` and `Noto Sans CJK SC`. Bundle an open-source `.ttf`/`.otf`/`.ttc` font (for example `NotoSansCJKsc-Regular.otf`) onto the board and pass either `--font-file` or `TQ_FONT_FILE`:

```bash
export TQ_FONT_FILE=/usr/share/fonts/NotoSansCJKsc-Regular.otf
```

Both `EdgeConsole` and `TactileQuickGallery` fall back cleanly across Linux CJK (`Noto Sans CJK SC`, `Source Han Sans SC`, `WenQuanYi Micro Hei`, `DejaVu Sans`) and monospace (`JetBrains Mono`, `DejaVu Sans Mono`, `Liberation Mono`, `monospace`) families.

---

## 3. Linux SocketCAN & UART Bring-Up

`edge_daemon` supports `--bus-mode auto|sim|hw` (default `auto`):

- `auto`: probes Linux `PF_CAN` (`--can-ifaces`, default `can0,can1`) and `termios` UART (`--uart-dev`, default `/dev/ttyS1`). Unbound channels seamlessly stay on simulation telemetry.
- `hw`: strictly requires physical/virtual kernel interfaces and marks unavailable channels offline with `WARN` logs.
- `sim`: forces pure simulation without opening `/dev/ttyS*` or `PF_CAN`.

### CAN Interface Setup (Hardware or Virtual Loopback)

```bash
# Physical CAN transceiver (example 500 kbps)
sudo ip link set can0 down || true
sudo ip link set can0 type can bitrate 500000 restart-ms 100
sudo ip link set can0 up

# Virtual loopback test on host or board without transceivers
sudo modprobe vcan
sudo ip link add dev vcan0 type vcan
sudo ip link set up vcan0
```

### UART / RS485 Setup

Ensure the HMI/daemon user belongs to `dialout` (or deploy a udev rule for `/dev/ttyS1`):

```bash
sudo usermod -aG dialout "$USER"
ls -l /dev/ttyS1
```

---

## 4. Target Launch & Resource Profiling

`scripts/run_linux_embedded.sh` manages `edge_daemon`, display/render environment variables (`QT_QPA_PLATFORM`, `QT_QUICK_BACKEND=software`, `QSG_RENDER_LOOP=basic`), `--font-file`, clean shutdown traps, and optional 1 Hz `/proc/<pid>` profiling:

```bash
./scripts/run_linux_embedded.sh \
  --bin-dir /opt/edge-console/bin \
  --qpa linuxfb \
  --backend software \
  --bus-mode auto \
  --can-ifaces can0,can1 \
  --uart-dev /dev/ttyS1 \
  --font-file /usr/share/fonts/NotoSansCJKsc-Regular.otf \
  --perf-log /tmp/edge_t153_perf.csv
```

---

## 5. On-Target Acceptance Checklist

Run the checklist below directly on T153 hardware:

1. **Cold Boot to Interactive Overview**: Measure wall time from `run_linux_embedded.sh` launch to visible connected snapshot (`<= 3 s` target on Cortex-A7).
2. **Display & Touch Calibration (`linuxfb` / `eglfs`)**: Verify `1024x600` layout without clipping, sharp CJK glyphs via `NativeTextRendering`, and responsive `>= 44 px` touch hit targets across Overview, Bus, Logs, and Settings.
3. **Steady-State Memory & CPU (`--perf-log`)**: Inspect `hmi_rss_kb` and `daemon_rss_kb` over a 10-minute stress run while streaming frames; confirm zero unbounded RSS growth.
4. **Live SocketCAN / UART I/O**: With `--bus-mode hw`, inject external CAN/UART frames (`cansend vcan0 18DAF110#02010D`) and transmit via `BusPage`; verify `rxCount`/`txCount` match kernel counters (`ip -details -statistics link show can0`).
5. **Daemon Crash Recovery**: `kill -9 "$(pgrep edge_daemon)"`, confirm `EdgeConsole` enters disconnected state without freezing QML input, restart `edge_daemon`, and confirm automatic snapshot re-hydration.
