#include "DaemonServer.h"

#include <algorithm>
#include <QDateTime>
#include <QHostAddress>
#include <QRandomGenerator>

namespace Edge {

DaemonServer::DaemonServer(const QString &socketName, int pollIntervalMs, QObject *parent)
    : DaemonServer(socketName, pollIntervalMs, DaemonOptions{}, parent) {}

DaemonServer::DaemonServer(const QString &socketName, int pollIntervalMs, const DaemonOptions &options, QObject *parent)
    : QObject(parent), m_socketName(socketName), m_options(options) {
    m_config.pollIntervalMs = qBound(200, pollIntervalMs, 5000);
    m_hwBus.setMode(m_options.busMode);
    initDeviceState();

    connect(&m_server, &QLocalServer::newConnection, this, &DaemonServer::onNewConnection);
    connect(&m_telemetryTimer, &QTimer::timeout, this, &DaemonServer::onTelemetryTick);
    connect(&m_busTimer, &QTimer::timeout, this, &DaemonServer::onBusTick);
    connect(&m_hwBus, &HardwareBusManager::frameReceived, this, &DaemonServer::onHardwareFrameReceived);
    connect(&m_hwBus, &HardwareBusManager::busError, this, &DaemonServer::onHardwareBusError);
}

DaemonServer::~DaemonServer() {
    stop();
}

void DaemonServer::initDeviceState() {
    m_busChannels = {
        BusChannelInfo{QStringLiteral("can0"), QStringLiteral("CAN-FD"), m_config.can0Bitrate, true, 1204, 882, 0},
        BusChannelInfo{QStringLiteral("can1"), QStringLiteral("CAN-FD"), 250000, true, 640, 412, 1},
        BusChannelInfo{QStringLiteral("uart1"), QStringLiteral("RS485"), m_config.uart1Baud, true, 9320, 9318, 0},
    };
    m_doChannels = {
        DoChannelInfo{QStringLiteral("DO0"), QStringLiteral("主接触器"), true},
        DoChannelInfo{QStringLiteral("DO1"), QStringLiteral("冷却风扇"), false},
        DoChannelInfo{QStringLiteral("DO2"), QStringLiteral("告警灯塔"), false},
        DoChannelInfo{QStringLiteral("DO3"), QStringLiteral("备用继电器"), false},
    };
    m_services = {
        ServiceInfo{QStringLiteral("edge-modbusd"), true, 1412, 3620},
        ServiceInfo{QStringLiteral("edge-cand"), true, 1458, 3618},
        ServiceInfo{QStringLiteral("e907-rpmsg"), true, 902, 3625},
        ServiceInfo{QStringLiteral("mqtt-bridge"), false, 0, 0},
    };
    m_alarms.clear();
    m_recentLogs.clear();
}

bool DaemonServer::start() {
    QLocalServer::removeServer(m_socketName);
    if (!m_server.listen(m_socketName)) {
        return false;
    }
    openHardwareChannels();
    m_telemetryTimer.start(m_config.pollIntervalMs);
    m_busTimer.start(350);
    emitLog(QStringLiteral("INFO"), QStringLiteral("daemon"),
            QStringLiteral("L3 daemon listening on %1").arg(m_socketName));
    return true;
}

void DaemonServer::openHardwareChannels() {
    if (m_options.busMode == HardwareBusManager::BusMode::Simulated) {
        emitLog(QStringLiteral("INFO"), QStringLiteral("bus"),
                QStringLiteral("Bus backend: simulated (forced by configuration)"));
        return;
    }

    int hwCount = 0;
    for (const QString &iface : m_options.canInterfaces) {
        const QString chId = iface.trimmed();
        if (chId.isEmpty()) continue;
        const bool ok = m_hwBus.openCanChannel(chId);
        if (ok) {
            ++hwCount;
            emitLog(QStringLiteral("INFO"), chId,
                    QStringLiteral("SocketCAN hardware channel attached"));
        } else if (m_options.busMode == HardwareBusManager::BusMode::Hardware) {
            for (auto &ch : m_busChannels) {
                if (ch.id == chId) ch.online = false;
            }
            emitLog(QStringLiteral("WARN"), chId,
                    QStringLiteral("SocketCAN unavailable in strict hardware mode; channel marked offline"));
        }
    }

    if (!m_options.uartDevice.trimmed().isEmpty()) {
        const bool ok = m_hwBus.openUartChannel(QStringLiteral("uart1"), m_options.uartDevice.trimmed(), m_config.uart1Baud);
        if (ok) {
            ++hwCount;
            emitLog(QStringLiteral("INFO"), QStringLiteral("uart1"),
                    QStringLiteral("UART hardware channel attached (%1 @ %2)").arg(m_options.uartDevice).arg(m_config.uart1Baud));
        } else if (m_options.busMode == HardwareBusManager::BusMode::Hardware) {
            for (auto &ch : m_busChannels) {
                if (ch.id == QStringLiteral("uart1")) ch.online = false;
            }
            emitLog(QStringLiteral("WARN"), QStringLiteral("uart1"),
                    QStringLiteral("UART device %1 unavailable in strict hardware mode; channel marked offline").arg(m_options.uartDevice));
        }
    }

    if (hwCount == 0 && m_options.busMode == HardwareBusManager::BusMode::Auto) {
        emitLog(QStringLiteral("INFO"), QStringLiteral("bus"),
                QStringLiteral("No Linux SocketCAN/UART hardware detected; falling back to simulated bus"));
    }
}

void DaemonServer::stop() {
    m_telemetryTimer.stop();
    m_busTimer.stop();
    m_hwBus.closeAll();
    const auto sockets = m_clients.keys();
    for (QLocalSocket *sock : sockets) {
        sock->disconnectFromServer();
        sock->deleteLater();
    }
    m_clients.clear();
    if (m_server.isListening()) {
        m_server.close();
    }
    QLocalServer::removeServer(m_socketName);
}

bool DaemonServer::isRunning() const {
    return m_server.isListening();
}

void DaemonServer::onNewConnection() {
    while (QLocalSocket *client = m_server.nextPendingConnection()) {
        m_clients.insert(client, QByteArray());
        connect(client, &QLocalSocket::readyRead, this, &DaemonServer::onClientReadyRead);
        connect(client, &QLocalSocket::disconnected, this, &DaemonServer::onClientDisconnected);

        // Immediately hydrate new HMI client with current snapshot & recent logs
        sendTo(client, QStringLiteral("snapshot"), Protocol::toJson(buildSnapshot()));
        for (const auto &entry : m_recentLogs) {
            sendTo(client, QStringLiteral("log"), Protocol::toJson(entry));
        }
        emitLog(QStringLiteral("INFO"), QStringLiteral("ipc"),
                QStringLiteral("HMI client connected (%1 active)").arg(m_clients.size()));
    }
}

void DaemonServer::onClientReadyRead() {
    auto *socket = qobject_cast<QLocalSocket *>(sender());
    if (!socket || !m_clients.contains(socket)) {
        return;
    }
    QByteArray &buf = m_clients[socket];
    buf.append(socket->readAll());

    while (true) {
        const int nl = buf.indexOf('\n');
        if (nl < 0) {
            break;
        }
        const QByteArray line = buf.left(nl);
        buf.remove(0, nl + 1);

        QString type;
        QJsonObject body;
        if (!Protocol::decodeLine(line, &type, &body)) {
            continue;
        }
        if (type == QStringLiteral("cmd")) {
            handleCommand(socket, Protocol::commandRequestFromJson(body));
        }
    }
}

void DaemonServer::onClientDisconnected() {
    auto *socket = qobject_cast<QLocalSocket *>(sender());
    if (!socket) {
        return;
    }
    m_clients.remove(socket);
    socket->deleteLater();
}

SystemSnapshot DaemonServer::buildSnapshot() {
    const HostMetrics host = m_collector.sample(m_config, m_thermalFault, m_fanPwmPercent);
    SystemSnapshot snap;
    snap.tsMs = QDateTime::currentMSecsSinceEpoch();
    snap.hostName = host.hostName;
    snap.platformTag = host.platformTag;
    snap.cpuPercent = host.cpuPercent;
    snap.memUsedMb = host.memUsedMb;
    snap.memTotalMb = host.memTotalMb;
    snap.tempCelsius = host.tempCelsius;
    snap.fanPwmPercent = m_fanPwmPercent;
    snap.uptimeSec = host.uptimeSec;

    bool rpmsgRunning = true;
    for (auto &sv : m_services) {
        if (sv.running) {
            sv.uptimeSec += qMax<qint64>(1, m_config.pollIntervalMs / 1000);
        }
        if (sv.name == QStringLiteral("e907-rpmsg")) {
            rpmsgRunning = sv.running;
        }
    }
    snap.e907Alive = rpmsgRunning;
    snap.e907JitterUs = rpmsgRunning ? (14.0 + QRandomGenerator::global()->bounded(90) * 0.1) : 0.0;
    snap.netInterfaces = host.netInterfaces;
    snap.busChannels = m_busChannels;
    snap.doChannels = m_doChannels;
    snap.services = m_services;
    snap.alarms = m_alarms;
    snap.config = m_config;
    return snap;
}

void DaemonServer::onTelemetryTick() {
    const SystemSnapshot snap = buildSnapshot();
    if (snap.tempCelsius >= 75.0) {
        upsertAlarm(QStringLiteral("ALM_TEMP_HIGH"), QStringLiteral("ERROR"), QStringLiteral("thermal"),
                    QStringLiteral("SoC 温度过高: %1 °C").arg(snap.tempCelsius, 0, 'f', 1));
    }
    if (!m_clients.isEmpty()) {
        broadcast(QStringLiteral("snapshot"), Protocol::toJson(snap));
    }
}

void DaemonServer::onBusTick() {
    if (m_busChannels.isEmpty() || m_options.busMode == HardwareBusManager::BusMode::Hardware) {
        return;
    }
    ++m_frameSeq;
    const int idx = static_cast<int>(m_frameSeq % static_cast<quint64>(m_busChannels.size()));
    BusChannelInfo &ch = m_busChannels[idx];
    if (!ch.online || m_hwBus.isHardwareBacked(ch.id)) {
        return;
    }

    BusFrame frame;
    frame.tsMs = QDateTime::currentMSecsSinceEpoch();
    frame.channelId = ch.id;
    frame.direction = (m_frameSeq % 3 == 0) ? QStringLiteral("TX") : QStringLiteral("RX");
    if (ch.protocol == QStringLiteral("CAN-FD")) {
        frame.frameId = QStringLiteral("0x%1").arg(0x180 + (m_frameSeq % 16), 3, 16, QLatin1Char('0')).toUpper();
        frame.dlc = 8;
    } else {
        frame.frameId = QStringLiteral("ADDR:%1").arg(1 + (m_frameSeq % 8), 2, 10, QLatin1Char('0'));
        frame.dlc = 6;
    }

    QStringList hexBytes;
    hexBytes.reserve(frame.dlc);
    for (int i = 0; i < frame.dlc; ++i) {
        const int b = QRandomGenerator::global()->bounded(256);
        hexBytes.append(QStringLiteral("%1").arg(b, 2, 16, QLatin1Char('0')).toUpper());
    }
    frame.payloadHex = hexBytes.join(QLatin1Char(' '));

    if (frame.direction == QStringLiteral("TX")) {
        ++ch.txCount;
    } else {
        ++ch.rxCount;
    }
    if (m_busFault && ch.id == QStringLiteral("can0") && (m_frameSeq % 4 == 0)) {
        ++ch.errCount;
    }

    if (!m_clients.isEmpty()) {
        broadcast(QStringLiteral("bus_frame"), Protocol::toJson(frame));
    }
}

void DaemonServer::onHardwareFrameReceived(const BusFrame &frame) {
    for (auto &ch : m_busChannels) {
        if (ch.id == frame.channelId) {
            ++ch.rxCount;
            break;
        }
    }
    if (!m_clients.isEmpty()) {
        broadcast(QStringLiteral("bus_frame"), Protocol::toJson(frame));
    }
}

void DaemonServer::onHardwareBusError(const QString &channelId, const QString &message) {
    for (auto &ch : m_busChannels) {
        if (ch.id == channelId) {
            ++ch.errCount;
            break;
        }
    }
    emitLog(QStringLiteral("WARN"), channelId, message);
}

void DaemonServer::broadcast(const QString &type, const QJsonObject &body) {
    const QByteArray payload = Protocol::encodeMessage(type, body);
    for (auto it = m_clients.begin(); it != m_clients.end(); ++it) {
        QLocalSocket *sock = it.key();
        if (sock && sock->state() == QLocalSocket::ConnectedState) {
            sock->write(payload);
        }
    }
}

void DaemonServer::sendTo(QLocalSocket *socket, const QString &type, const QJsonObject &body) {
    if (socket && socket->state() == QLocalSocket::ConnectedState) {
        socket->write(Protocol::encodeMessage(type, body));
    }
}

void DaemonServer::emitLog(const QString &level, const QString &source, const QString &message) {
    LogEntry entry;
    entry.tsMs = QDateTime::currentMSecsSinceEpoch();
    entry.level = level;
    entry.source = source;
    entry.message = message;

    m_recentLogs.append(entry);
    while (m_recentLogs.size() > 200) {
        m_recentLogs.removeFirst();
    }
    broadcast(QStringLiteral("log"), Protocol::toJson(entry));
}

void DaemonServer::upsertAlarm(const QString &id, const QString &severity, const QString &source, const QString &message) {
    for (auto &a : m_alarms) {
        if (a.id == id) {
            a.message = message;
            a.tsMs = QDateTime::currentMSecsSinceEpoch();
            return;
        }
    }
    AlarmItem item;
    item.id = id;
    item.severity = severity;
    item.source = source;
    item.message = message;
    item.tsMs = QDateTime::currentMSecsSinceEpoch();
    item.acked = false;
    m_alarms.prepend(item);
    emitLog(severity, source, message);
}

void DaemonServer::handleCommand(QLocalSocket *socket, const CommandRequest &req) {
    const CommandReply reply = executeCommand(req);
    sendTo(socket, QStringLiteral("reply"), Protocol::toJson(reply));
    // Push updated snapshot promptly after state-mutating commands
    if (reply.ok && req.action != QStringLiteral("get_snapshot")) {
        broadcast(QStringLiteral("snapshot"), Protocol::toJson(buildSnapshot()));
    }
}

CommandReply DaemonServer::executeCommand(const CommandRequest &req) {
    CommandReply rep;
    rep.id = req.id;
    rep.action = req.action;

    if (req.action == QStringLiteral("get_snapshot")) {
        rep.ok = true;
        rep.data = Protocol::toJson(buildSnapshot());
        return rep;
    }

    if (req.action == QStringLiteral("toggle_do")) {
        const QString id = req.params.value(QStringLiteral("id")).toString();
        const bool state = req.params.value(QStringLiteral("state")).toBool();
        for (auto &d : m_doChannels) {
            if (d.id == id) {
                d.state = state;
                rep.ok = true;
                rep.message = QStringLiteral("%1 -> %2").arg(id, state ? QStringLiteral("ON") : QStringLiteral("OFF"));
                emitLog(QStringLiteral("INFO"), QStringLiteral("io"), rep.message);
                return rep;
            }
        }
        rep.ok = false;
        rep.message = QStringLiteral("未知 DO 通道: %1").arg(id);
        return rep;
    }

    if (req.action == QStringLiteral("set_pwm")) {
        const int percent = qBound(0, req.params.value(QStringLiteral("percent")).toInt(m_fanPwmPercent), 100);
        m_fanPwmPercent = percent;
        rep.ok = true;
        rep.message = QStringLiteral("PWM0 冷却风扇 -> %1%").arg(percent);
        emitLog(QStringLiteral("INFO"), QStringLiteral("pwm"), rep.message);
        return rep;
    }

    if (req.action == QStringLiteral("send_test_frame")) {
        const QString chId = req.params.value(QStringLiteral("channelId")).toString(QStringLiteral("can0"));
        const QString payloadHex = req.params.value(QStringLiteral("payloadHex")).toString(QStringLiteral("AA 55 01 02 03 04 05 06")).trimmed();
        const QString reqFrameId = req.params.value(QStringLiteral("frameId")).toString().trimmed();
        for (auto &ch : m_busChannels) {
            if (ch.id == chId) {
                if (!ch.online) {
                    rep.ok = false;
                    rep.message = QStringLiteral("通道 %1 离线").arg(chId);
                    return rep;
                }
                const QString effectiveFrameId = !reqFrameId.isEmpty()
                    ? reqFrameId
                    : (ch.protocol == QStringLiteral("CAN-FD") ? QStringLiteral("0x7DF") : QStringLiteral("TEST"));
                QString normalizedPayload = payloadHex;
                int dlc = payloadHex.split(QLatin1Char(' '), Qt::SkipEmptyParts).size();

                if (m_hwBus.isHardwareBacked(chId)) {
                    QByteArray rawPayload;
                    if (!HardwareBusManager::parseHexPayload(payloadHex, &rawPayload)) {
                        rep.ok = false;
                        rep.message = QStringLiteral("十六进制负载格式无效: %1").arg(payloadHex);
                        return rep;
                    }
                    quint32 canId = 0x7DFu;
                    if (ch.protocol == QStringLiteral("CAN-FD") && !HardwareBusManager::parseCanId(effectiveFrameId, &canId)) {
                        rep.ok = false;
                        rep.message = QStringLiteral("CAN 帧 ID 格式无效: %1").arg(effectiveFrameId);
                        return rep;
                    }
                    QString hwErr;
                    if (!m_hwBus.sendFrame(chId, canId, rawPayload, &hwErr)) {
                        ++ch.errCount;
                        emitLog(QStringLiteral("WARN"), chId, QStringLiteral("TX 失败: %1").arg(hwErr));
                        rep.ok = false;
                        rep.message = QStringLiteral("硬件发送失败: %1").arg(hwErr);
                        return rep;
                    }
                    normalizedPayload = HardwareBusManager::formatHexPayload(rawPayload);
                    dlc = rawPayload.size();
                }

                ++ch.txCount;
                BusFrame frame;
                frame.tsMs = QDateTime::currentMSecsSinceEpoch();
                frame.channelId = chId;
                frame.direction = QStringLiteral("TX");
                frame.frameId = effectiveFrameId;
                frame.payloadHex = normalizedPayload;
                frame.dlc = dlc;
                broadcast(QStringLiteral("bus_frame"), Protocol::toJson(frame));
                emitLog(QStringLiteral("INFO"), chId, QStringLiteral("TX %1 [%2]").arg(frame.frameId, frame.payloadHex));
                rep.ok = true;
                rep.message = QStringLiteral("已发送到 %1").arg(chId);
                return rep;
            }
        }
        rep.ok = false;
        rep.message = QStringLiteral("通道不存在: %1").arg(chId);
        return rep;
    }

    if (req.action == QStringLiteral("ack_alarm")) {
        const QString alarmId = req.params.value(QStringLiteral("id")).toString();
        bool found = false;
        for (auto &a : m_alarms) {
            if (alarmId.isEmpty() || a.id == alarmId) {
                a.acked = true;
                found = true;
            }
        }
        rep.ok = found;
        rep.message = found ? QStringLiteral("告警已确认") : QStringLiteral("未找到告警");
        if (found) {
            emitLog(QStringLiteral("INFO"), QStringLiteral("alarm"),
                    alarmId.isEmpty() ? QStringLiteral("全部告警已确认") : QStringLiteral("确认告警 %1").arg(alarmId));
        }
        return rep;
    }

    if (req.action == QStringLiteral("toggle_service")) {
        const QString name = req.params.value(QStringLiteral("name")).toString();
        const bool startFlag = req.params.value(QStringLiteral("running")).toBool();
        for (auto &sv : m_services) {
            if (sv.name == name) {
                sv.running = startFlag;
                sv.pid = startFlag ? static_cast<int>(1000 + QRandomGenerator::global()->bounded(8000)) : 0;
                sv.uptimeSec = 0;
                rep.ok = true;
                rep.message = QStringLiteral("%1 %2").arg(name, startFlag ? QStringLiteral("已启动") : QStringLiteral("已停止"));
                emitLog(startFlag ? QStringLiteral("INFO") : QStringLiteral("WARN"), QStringLiteral("systemd"), rep.message);
                return rep;
            }
        }
        rep.ok = false;
        rep.message = QStringLiteral("服务不存在: %1").arg(name);
        return rep;
    }

    if (req.action == QStringLiteral("update_config")) {
        const DeviceConfig next = Protocol::configFromJson(req.params);
        QHostAddress addr;
        if (!addr.setAddress(next.eth0Ip) || !addr.setAddress(next.eth0Mask) || !addr.setAddress(next.eth0Gateway)) {
            rep.ok = false;
            rep.message = QStringLiteral("IP / 掩码 / 网关格式无效");
            return rep;
        }
        if (next.can0Bitrate < 50000 || next.can0Bitrate > 5000000) {
            rep.ok = false;
            rep.message = QStringLiteral("CAN0 波特率越界 (50000~5000000)");
            return rep;
        }
        if (next.uart1Baud < 9600 || next.uart1Baud > 921600) {
            rep.ok = false;
            rep.message = QStringLiteral("UART1 波特率越界 (9600~921600)");
            return rep;
        }
        m_config = next;
        m_config.pollIntervalMs = qBound(200, next.pollIntervalMs, 5000);
        m_telemetryTimer.setInterval(m_config.pollIntervalMs);
        for (auto &ch : m_busChannels) {
            if (ch.id == QStringLiteral("can0")) ch.baudRate = m_config.can0Bitrate;
            if (ch.id == QStringLiteral("uart1")) ch.baudRate = m_config.uart1Baud;
        }
        if (m_hwBus.isHardwareBacked(QStringLiteral("uart1")) && !m_options.uartDevice.trimmed().isEmpty()) {
            m_hwBus.openUartChannel(QStringLiteral("uart1"), m_options.uartDevice.trimmed(), m_config.uart1Baud);
        }
        rep.ok = true;
        rep.message = QStringLiteral("配置已下发并生效");
        emitLog(QStringLiteral("INFO"), QStringLiteral("config"),
                QStringLiteral("eth0=%1 can0=%2 uart1=%3 poll=%4ms")
                    .arg(m_config.eth0Ip)
                    .arg(m_config.can0Bitrate)
                    .arg(m_config.uart1Baud)
                    .arg(m_config.pollIntervalMs));
        return rep;
    }

    if (req.action == QStringLiteral("inject_fault")) {
        const QString kind = req.params.value(QStringLiteral("kind")).toString();
        if (kind == QStringLiteral("thermal")) {
            m_thermalFault = !m_thermalFault;
            if (m_thermalFault) {
                upsertAlarm(QStringLiteral("ALM_TEMP_HIGH"), QStringLiteral("ERROR"), QStringLiteral("thermal"),
                            QStringLiteral("注入故障：SoC 温度越限 (>80 °C)"));
            } else {
                m_alarms.erase(std::remove_if(m_alarms.begin(), m_alarms.end(), [](const AlarmItem &a) {
                    return a.id == QStringLiteral("ALM_TEMP_HIGH");
                }), m_alarms.end());
                emitLog(QStringLiteral("INFO"), QStringLiteral("thermal"), QStringLiteral("温度告警已恢复"));
            }
            rep.ok = true;
            rep.message = m_thermalFault ? QStringLiteral("已注入高温故障") : QStringLiteral("已恢复高温故障");
            return rep;
        }
        if (kind == QStringLiteral("can_err")) {
            m_busFault = !m_busFault;
            if (m_busFault) {
                upsertAlarm(QStringLiteral("ALM_CAN0_ERR"), QStringLiteral("WARN"), QStringLiteral("can0"),
                            QStringLiteral("CAN0 总线错误帧率升高"));
            } else {
                m_alarms.erase(std::remove_if(m_alarms.begin(), m_alarms.end(), [](const AlarmItem &a) {
                    return a.id == QStringLiteral("ALM_CAN0_ERR");
                }), m_alarms.end());
                emitLog(QStringLiteral("INFO"), QStringLiteral("can0"), QStringLiteral("CAN0 总线故障已清除"));
            }
            rep.ok = true;
            rep.message = m_busFault ? QStringLiteral("已注入 CAN0 错误帧") : QStringLiteral("已恢复 CAN0 总线");
            return rep;
        }
        rep.ok = false;
        rep.message = QStringLiteral("未知故障类型");
        return rep;
    }

    if (req.action == QStringLiteral("reboot_device")) {
        emitLog(QStringLiteral("WARN"), QStringLiteral("system"), QStringLiteral("收到软重启指令（仿真模式仅重置计数器）"));
        m_thermalFault = false;
        m_busFault = false;
        m_alarms.clear();
        for (auto &ch : m_busChannels) {
            ch.errCount = 0;
        }
        rep.ok = true;
        rep.message = QStringLiteral("软重启指令已受理");
        return rep;
    }

    rep.ok = false;
    rep.message = QStringLiteral("不支持的指令: %1").arg(req.action);
    return rep;
}

} // namespace Edge
