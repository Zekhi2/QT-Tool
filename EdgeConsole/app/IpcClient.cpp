#include "IpcClient.h"

#include <QDateTime>

namespace Edge {

IpcClient::IpcClient(const QString &socketName, QObject *parent)
    : QObject(parent), m_socketName(socketName) {
    connect(&m_socket, &QLocalSocket::connected, this, &IpcClient::onConnected);
    connect(&m_socket, &QLocalSocket::disconnected, this, &IpcClient::onDisconnected);
    connect(&m_socket, &QLocalSocket::errorOccurred, this, &IpcClient::onSocketError);
    connect(&m_socket, &QLocalSocket::readyRead, this, &IpcClient::onReadyRead);

    m_reconnectTimer.setInterval(1000);
    connect(&m_reconnectTimer, &QTimer::timeout, this, &IpcClient::tryConnect);

    m_timeoutTimer.setInterval(500);
    connect(&m_timeoutTimer, &QTimer::timeout, this, &IpcClient::checkPendingTimeouts);
}

IpcClient::~IpcClient() {
    stop();
}

void IpcClient::start() {
    m_running = true;
    m_timeoutTimer.start();
    tryConnect();
}

void IpcClient::stop() {
    m_running = false;
    m_reconnectTimer.stop();
    m_timeoutTimer.stop();
    m_socket.abort();
    m_readBuffer.clear();
    failAllPending(QStringLiteral("客户端已停止"));
    setState(State::Disconnected);
}

void IpcClient::setState(State next) {
    if (m_state == next) {
        return;
    }
    m_state = next;
    emit stateChanged(m_state);
}

void IpcClient::tryConnect() {
    if (!m_running || m_socket.state() == QLocalSocket::ConnectedState ||
        m_socket.state() == QLocalSocket::ConnectingState) {
        return;
    }
    setState(State::Connecting);
    m_socket.connectToServer(m_socketName);
}

void IpcClient::onConnected() {
    m_reconnectTimer.stop();
    m_readBuffer.clear();
    setState(State::Connected);
}

void IpcClient::onDisconnected() {
    m_readBuffer.clear();
    failAllPending(QStringLiteral("L3 守护进程已断开"));
    setState(State::Disconnected);
    if (m_running && !m_reconnectTimer.isActive()) {
        m_reconnectTimer.start();
    }
}

void IpcClient::onSocketError(QLocalSocket::LocalSocketError) {
    if (m_socket.state() != QLocalSocket::ConnectedState) {
        setState(State::Disconnected);
        if (m_running && !m_reconnectTimer.isActive()) {
            m_reconnectTimer.start();
        }
    }
}

void IpcClient::onReadyRead() {
    m_readBuffer.append(m_socket.readAll());
    while (true) {
        const int nl = m_readBuffer.indexOf('\n');
        if (nl < 0) {
            break;
        }
        const QByteArray line = m_readBuffer.left(nl);
        m_readBuffer.remove(0, nl + 1);

        QString type;
        QJsonObject body;
        if (!Protocol::decodeLine(line, &type, &body)) {
            continue;
        }

        if (type == QStringLiteral("snapshot")) {
            emit snapshotReceived(Protocol::snapshotFromJson(body));
        } else if (type == QStringLiteral("bus_frame")) {
            emit busFrameReceived(Protocol::busFrameFromJson(body));
        } else if (type == QStringLiteral("log")) {
            emit logReceived(Protocol::logEntryFromJson(body));
        } else if (type == QStringLiteral("reply")) {
            const CommandReply rep = Protocol::commandReplyFromJson(body);
            m_pending.remove(rep.id);
            emit commandReplyReceived(rep);
        }
    }
}

QString IpcClient::sendCommand(const QString &action, const QJsonObject &params) {
    const QString id = QStringLiteral("cmd_%1").arg(++m_cmdSeq);
    if (m_state != State::Connected) {
        CommandReply rep;
        rep.id = id;
        rep.action = action;
        rep.ok = false;
        rep.message = QStringLiteral("未连接到 L3 守护进程");
        QMetaObject::invokeMethod(this, [this, rep]() {
            emit commandReplyReceived(rep);
        }, Qt::QueuedConnection);
        return id;
    }

    CommandRequest req;
    req.id = id;
    req.action = action;
    req.params = params;

    m_pending.insert(id, PendingCmd{action, QDateTime::currentMSecsSinceEpoch()});
    m_socket.write(Protocol::encodeMessage(QStringLiteral("cmd"), Protocol::toJson(req)));
    return id;
}

void IpcClient::checkPendingTimeouts() {
    if (m_pending.isEmpty()) {
        return;
    }
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    QStringList expiredIds;
    for (auto it = m_pending.constBegin(); it != m_pending.constEnd(); ++it) {
        if (now - it.value().sentAtMs >= 3000) {
            expiredIds.append(it.key());
        }
    }
    for (const QString &id : expiredIds) {
        const PendingCmd cmd = m_pending.take(id);
        CommandReply rep;
        rep.id = id;
        rep.action = cmd.action;
        rep.ok = false;
        rep.message = QStringLiteral("指令响应超时");
        emit commandReplyReceived(rep);
    }
}

void IpcClient::failAllPending(const QString &reason) {
    if (m_pending.isEmpty()) {
        return;
    }
    const auto pendingCopy = m_pending;
    m_pending.clear();
    for (auto it = pendingCopy.constBegin(); it != pendingCopy.constEnd(); ++it) {
        CommandReply rep;
        rep.id = it.key();
        rep.action = it.value().action;
        rep.ok = false;
        rep.message = reason;
        emit commandReplyReceived(rep);
    }
}

} // namespace Edge
