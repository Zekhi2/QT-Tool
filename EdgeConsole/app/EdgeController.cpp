#include "EdgeController.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QStandardPaths>
#include <QTextStream>

namespace Edge {

EdgeController::EdgeController(const QString &socketName, QObject *parent)
    : QObject(parent), m_client(socketName) {
    m_busFilter.setSourceModel(&m_busSource);
    m_logFilter.setSourceModel(&m_logSource);

    connect(&m_client, &IpcClient::stateChanged, this, &EdgeController::onClientStateChanged);
    connect(&m_client, &IpcClient::snapshotReceived, this, &EdgeController::onSnapshotReceived);
    connect(&m_client, &IpcClient::busFrameReceived, this, &EdgeController::onBusFrameReceived);
    connect(&m_client, &IpcClient::logReceived, this, &EdgeController::onLogReceived);
    connect(&m_client, &IpcClient::commandReplyReceived, this, &EdgeController::onCommandReply);
}

void EdgeController::start() {
    m_client.start();
}

bool EdgeController::connected() const {
    return m_client.isConnected();
}

QString EdgeController::connectionStateText() const {
    switch (m_client.state()) {
    case IpcClient::State::Connected: return QStringLiteral("L3 已连接");
    case IpcClient::State::Connecting: return QStringLiteral("连接中...");
    case IpcClient::State::Disconnected: return QStringLiteral("L3 失联");
    }
    return QStringLiteral("L3 失联");
}

QString EdgeController::uptimeText() const {
    const qint64 total = m_snapshot.uptimeSec;
    const qint64 h = total / 3600;
    const qint64 m = (total % 3600) / 60;
    const qint64 s = total % 60;
    return QStringLiteral("%1:%2:%3")
        .arg(h, 2, 10, QLatin1Char('0'))
        .arg(m, 2, 10, QLatin1Char('0'))
        .arg(s, 2, 10, QLatin1Char('0'));
}

void EdgeController::setBusChannelFilter(const QString &value) {
    if (m_busChannelFilter == value) return;
    m_busChannelFilter = value;
    m_busFilter.setChannelFilter(value);
    emit filtersChanged();
}

void EdgeController::setBusPaused(bool value) {
    if (m_busPaused == value) return;
    m_busPaused = value;
    emit filtersChanged();
}

void EdgeController::setLogLevelFilter(const QString &value) {
    if (m_logLevelFilter == value) return;
    m_logLevelFilter = value;
    m_logFilter.setLevelFilter(value);
    emit filtersChanged();
}

void EdgeController::setLogKeyword(const QString &value) {
    if (m_logKeyword == value) return;
    m_logKeyword = value;
    m_logFilter.setKeyword(value);
    emit filtersChanged();
}

void EdgeController::setLogPaused(bool value) {
    if (m_logPaused == value) return;
    m_logPaused = value;
    emit filtersChanged();
}

void EdgeController::onClientStateChanged(IpcClient::State state) {
    emit connectionChanged();
    if (state == IpcClient::State::Connected) {
        if (m_wasEverConnected) {
            emit toastRequested(QStringLiteral("已重新连接到 L3 守护进程"), QStringLiteral("ok"));
        }
        m_wasEverConnected = true;
    } else if (state == IpcClient::State::Disconnected && m_wasEverConnected) {
        emit toastRequested(QStringLiteral("L3 守护进程连接断开，正在重连..."), QStringLiteral("danger"));
    }
}

void EdgeController::onSnapshotReceived(const SystemSnapshot &snapshot) {
    m_snapshot = snapshot;

    m_cpuHistory.append(snapshot.cpuPercent);
    while (m_cpuHistory.size() > 60) {
        m_cpuHistory.removeFirst();
    }
    m_tempHistory.append(snapshot.tempCelsius);
    while (m_tempHistory.size() > 60) {
        m_tempHistory.removeFirst();
    }

    m_netInterfaces.clear();
    for (const auto &n : snapshot.netInterfaces) {
        m_netInterfaces.append(QVariantMap{
            {QStringLiteral("name"), n.name},
            {QStringLiteral("ip"), n.ip},
            {QStringLiteral("linkUp"), n.linkUp},
            {QStringLiteral("rxKbps"), n.rxKbps},
            {QStringLiteral("txKbps"), n.txKbps},
        });
    }

    m_busChannels.clear();
    for (const auto &b : snapshot.busChannels) {
        m_busChannels.append(QVariantMap{
            {QStringLiteral("id"), b.id},
            {QStringLiteral("protocol"), b.protocol},
            {QStringLiteral("baudRate"), b.baudRate},
            {QStringLiteral("online"), b.online},
            {QStringLiteral("rxCount"), static_cast<qint64>(b.rxCount)},
            {QStringLiteral("txCount"), static_cast<qint64>(b.txCount)},
            {QStringLiteral("errCount"), static_cast<qint64>(b.errCount)},
        });
    }

    m_doChannels.clear();
    for (const auto &d : snapshot.doChannels) {
        m_doChannels.append(QVariantMap{
            {QStringLiteral("id"), d.id},
            {QStringLiteral("name"), d.name},
            {QStringLiteral("state"), d.state},
        });
    }

    m_services.clear();
    for (const auto &s : snapshot.services) {
        m_services.append(QVariantMap{
            {QStringLiteral("name"), s.name},
            {QStringLiteral("running"), s.running},
            {QStringLiteral("pid"), s.pid},
            {QStringLiteral("uptimeSec"), s.uptimeSec},
        });
    }

    m_alarms.clear();
    m_unackedAlarmCount = 0;
    for (const auto &a : snapshot.alarms) {
        if (!a.acked) {
            ++m_unackedAlarmCount;
        }
        m_alarms.append(QVariantMap{
            {QStringLiteral("id"), a.id},
            {QStringLiteral("severity"), a.severity},
            {QStringLiteral("source"), a.source},
            {QStringLiteral("message"), a.message},
            {QStringLiteral("timeText"), QDateTime::fromMSecsSinceEpoch(a.tsMs).toString(QStringLiteral("HH:mm:ss"))},
            {QStringLiteral("acked"), a.acked},
        });
    }

    m_config = QVariantMap{
        {QStringLiteral("eth0Ip"), snapshot.config.eth0Ip},
        {QStringLiteral("eth0Mask"), snapshot.config.eth0Mask},
        {QStringLiteral("eth0Gateway"), snapshot.config.eth0Gateway},
        {QStringLiteral("can0Bitrate"), snapshot.config.can0Bitrate},
        {QStringLiteral("uart1Baud"), snapshot.config.uart1Baud},
        {QStringLiteral("pollIntervalMs"), snapshot.config.pollIntervalMs},
    };

    emit snapshotChanged();
}

void EdgeController::onBusFrameReceived(const BusFrame &frame) {
    if (!m_busPaused) {
        m_busSource.appendFrame(frame);
    }
}

void EdgeController::onLogReceived(const LogEntry &entry) {
    if (!m_logPaused) {
        m_logSource.appendLog(entry);
    }
}

void EdgeController::onCommandReply(const CommandReply &reply) {
    if (!reply.message.isEmpty()) {
        emit toastRequested(reply.message, reply.ok ? QStringLiteral("ok") : QStringLiteral("danger"));
    }
}

void EdgeController::toggleDo(const QString &id, bool state) {
    m_client.sendCommand(QStringLiteral("toggle_do"), QJsonObject{
        {QStringLiteral("id"), id},
        {QStringLiteral("state"), state},
    });
}

void EdgeController::setFanPwm(int percent) {
    m_client.sendCommand(QStringLiteral("set_pwm"), QJsonObject{
        {QStringLiteral("percent"), qBound(0, percent, 100)},
    });
}

void EdgeController::setPollInterval(int ms) {
    updateConfig(
        m_snapshot.config.eth0Ip,
        m_snapshot.config.eth0Mask,
        m_snapshot.config.eth0Gateway,
        m_snapshot.config.can0Bitrate,
        m_snapshot.config.uart1Baud,
        qBound(200, ms, 5000));
}

void EdgeController::sendTestFrame(const QString &channelId, const QString &payloadHex) {
    m_client.sendCommand(QStringLiteral("send_test_frame"), QJsonObject{
        {QStringLiteral("channelId"), channelId},
        {QStringLiteral("payloadHex"), payloadHex},
    });
}

void EdgeController::ackAlarm(const QString &id) {
    m_client.sendCommand(QStringLiteral("ack_alarm"), QJsonObject{
        {QStringLiteral("id"), id},
    });
}

void EdgeController::toggleService(const QString &name, bool running) {
    m_client.sendCommand(QStringLiteral("toggle_service"), QJsonObject{
        {QStringLiteral("name"), name},
        {QStringLiteral("running"), running},
    });
}

void EdgeController::updateConfig(const QString &ip, const QString &mask, const QString &gateway,
                                  int can0Bitrate, int uart1Baud, int pollIntervalMs) {
    m_client.sendCommand(QStringLiteral("update_config"), QJsonObject{
        {QStringLiteral("eth0Ip"), ip.trimmed()},
        {QStringLiteral("eth0Mask"), mask.trimmed()},
        {QStringLiteral("eth0Gateway"), gateway.trimmed()},
        {QStringLiteral("can0Bitrate"), can0Bitrate},
        {QStringLiteral("uart1Baud"), uart1Baud},
        {QStringLiteral("pollIntervalMs"), pollIntervalMs},
    });
}

void EdgeController::injectFault(const QString &kind) {
    m_client.sendCommand(QStringLiteral("inject_fault"), QJsonObject{
        {QStringLiteral("kind"), kind},
    });
}

void EdgeController::rebootDevice() {
    m_client.sendCommand(QStringLiteral("reboot_device"));
}

void EdgeController::clearBusFrames() {
    m_busSource.clear();
}

void EdgeController::clearLogs() {
    m_logSource.clear();
}

void EdgeController::exportLogs() {
    const QString dirPath = QStandardPaths::writableLocation(QStandardPaths::TempLocation);
    const QString fileName = QStringLiteral("edge_logs_%1.txt")
        .arg(QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd_HHmmss")));
    const QString fullPath = QDir(dirPath).filePath(fileName);

    QFile file(fullPath);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        emit toastRequested(QStringLiteral("日志导出失败"), QStringLiteral("danger"));
        return;
    }
    QTextStream out(&file);
    const auto list = m_logSource.entries();
    for (int i = list.size() - 1; i >= 0; --i) {
        const auto &e = list.at(i);
        out << QDateTime::fromMSecsSinceEpoch(e.tsMs).toString(Qt::ISODateWithMs)
            << " [" << e.level << "] [" << e.source << "] " << e.message << "\n";
    }
    emit toastRequested(QStringLiteral("已导出: %1").arg(fullPath), QStringLiteral("ok"));
}

} // namespace Edge
