#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

BIN_DIR="${BIN_DIR:-${REPO_ROOT}/bin}"
if [[ ! -x "${BIN_DIR}/EdgeConsole" && -x "${SCRIPT_DIR}/EdgeConsole" ]]; then
    BIN_DIR="${SCRIPT_DIR}"
fi

BACKEND="software"
QPA="auto"
FONT_FILE="${TQ_FONT_FILE:-}"
BUS_MODE="auto"
CAN_IFACES="can0,can1"
UART_DEV="/dev/ttyS1"
SOCKET_NAME="edge_console_ipc"
POLL_MS="500"
EMBEDDED_FLAG="--embedded"
SIZE_ARG=""
PERF_LOG=""
EXTRA_DAEMON=1

usage() {
    cat <<'EOF'
Usage: run_linux_embedded.sh [options]

Options:
  --bin-dir <dir>       Directory containing edge_daemon and EdgeConsole
  --backend <mode>      Qt Quick backend: auto | software | opengl (default: software)
  --qpa <platform>      Qt QPA plugin: auto | linuxfb | eglfs | wayland | xcb (default: auto)
  --font-file <path>    Path to .ttf/.otf/.ttc CJK font loaded at startup (sets TQ_FONT_FILE)
  --bus-mode <mode>     Daemon bus mode: auto | sim | hw (default: auto)
  --can-ifaces <list>   Comma-separated SocketCAN interfaces (default: can0,can1)
  --uart-dev <path>     UART serial device path for uart1 (default: /dev/ttyS1)
  --socket <name>       Local IPC socket name (default: edge_console_ipc)
  --interval <ms>       Daemon telemetry interval in ms (default: 500)
  --size <WxH>          Override EdgeConsole window size (e.g. 1024x600)
  --desktop             Do not pass --embedded to EdgeConsole
  --no-daemon           Do not spawn edge_daemon (connect to external daemon)
  --perf-log <csv>      Record 1 Hz RSS (kB) and process stats to CSV for target validation
  -h, --help            Show this help
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --bin-dir) BIN_DIR="$2"; shift 2 ;;
        --backend) BACKEND="$2"; shift 2 ;;
        --qpa) QPA="$2"; shift 2 ;;
        --font-file) FONT_FILE="$2"; shift 2 ;;
        --bus-mode) BUS_MODE="$2"; shift 2 ;;
        --can-ifaces) CAN_IFACES="$2"; shift 2 ;;
        --uart-dev) UART_DEV="$2"; shift 2 ;;
        --socket) SOCKET_NAME="$2"; shift 2 ;;
        --interval) POLL_MS="$2"; shift 2 ;;
        --size) SIZE_ARG="$2"; shift 2 ;;
        --desktop) EMBEDDED_FLAG=""; shift ;;
        --no-daemon) EXTRA_DAEMON=0; shift ;;
        --perf-log) PERF_LOG="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage; exit 2 ;;
    esac
done

EDGE_BIN="${BIN_DIR}/EdgeConsole"
DAEMON_BIN="${BIN_DIR}/edge_daemon"

if [[ ! -x "${EDGE_BIN}" ]]; then
    echo "EdgeConsole binary not found or not executable: ${EDGE_BIN}" >&2
    exit 1
fi
if [[ "${EXTRA_DAEMON}" -eq 1 && ! -x "${DAEMON_BIN}" ]]; then
    echo "edge_daemon binary not found or not executable: ${DAEMON_BIN}" >&2
    exit 1
fi

if [[ "${QPA}" != "auto" ]]; then
    export QT_QPA_PLATFORM="${QPA}"
fi

case "${BACKEND}" in
    software)
        export QT_QUICK_BACKEND="software"
        export QSG_RENDER_LOOP="${QSG_RENDER_LOOP:-basic}"
        ;;
    opengl)
        export QT_QUICK_BACKEND="opengl"
        ;;
    auto) ;;
    *)
        echo "Invalid --backend value: ${BACKEND}" >&2
        exit 2
        ;;
esac

if [[ -n "${FONT_FILE}" ]]; then
    export TQ_FONT_FILE="${FONT_FILE}"
fi

DAEMON_PID=""
PERF_PID=""

cleanup() {
    if [[ -n "${PERF_PID}" ]] && kill -0 "${PERF_PID}" 2>/dev/null; then
        kill "${PERF_PID}" 2>/dev/null || true
        wait "${PERF_PID}" 2>/dev/null || true
    fi
    if [[ -n "${DAEMON_PID}" ]] && kill -0 "${DAEMON_PID}" 2>/dev/null; then
        kill -TERM "${DAEMON_PID}" 2>/dev/null || true
        wait "${DAEMON_PID}" 2>/dev/null || true
    fi
}
trap cleanup EXIT INT TERM

if [[ "${EXTRA_DAEMON}" -eq 1 ]]; then
    "${DAEMON_BIN}" \
        --socket "${SOCKET_NAME}" \
        --interval "${POLL_MS}" \
        --bus-mode "${BUS_MODE}" \
        --can-ifaces "${CAN_IFACES}" \
        --uart-dev "${UART_DEV}" &
    DAEMON_PID=$!
    sleep 0.3
fi

HMI_ARGS=(--socket "${SOCKET_NAME}")
if [[ -n "${EMBEDDED_FLAG}" ]]; then
    HMI_ARGS+=("${EMBEDDED_FLAG}")
fi
if [[ "${BACKEND}" == "software" ]]; then
    HMI_ARGS+=(--software)
fi
if [[ -n "${SIZE_ARG}" ]]; then
    HMI_ARGS+=(--size "${SIZE_ARG}")
fi
if [[ -n "${FONT_FILE}" ]]; then
    HMI_ARGS+=(--font-file "${FONT_FILE}")
fi

"${EDGE_BIN}" "${HMI_ARGS[@]}" &
HMI_PID=$!

if [[ -n "${PERF_LOG}" ]]; then
    mkdir -p "$(dirname "${PERF_LOG}")"
    echo "timestamp_iso,hmi_rss_kb,hmi_threads,daemon_rss_kb,hmi_cpu_ticks" > "${PERF_LOG}"
    (
        while kill -0 "${HMI_PID}" 2>/dev/null; do
            ts="$(date -Iseconds)"
            hmi_rss="$(awk '/VmRSS:/ {print $2}' "/proc/${HMI_PID}/status" 2>/dev/null || echo 0)"
            hmi_thr="$(awk '/Threads:/ {print $2}' "/proc/${HMI_PID}/status" 2>/dev/null || echo 0)"
            hmi_ticks="$(awk '{print ($14 + $15)}' "/proc/${HMI_PID}/stat" 2>/dev/null || echo 0)"
            if [[ -n "${DAEMON_PID}" ]] && kill -0 "${DAEMON_PID}" 2>/dev/null; then
                d_rss="$(awk '/VmRSS:/ {print $2}' "/proc/${DAEMON_PID}/status" 2>/dev/null || echo 0)"
            else
                d_rss=0
            fi
            echo "${ts},${hmi_rss},${hmi_thr},${d_rss},${hmi_ticks}" >> "${PERF_LOG}"
            sleep 1
        done
    ) &
    PERF_PID=$!
fi

wait "${HMI_PID}"
