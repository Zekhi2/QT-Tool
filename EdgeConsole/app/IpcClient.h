#pragma once

#include "EdgeProtocol.h"

#include <QHash>
#include <QLocalSocket>
#include <QObject>
#include <QTimer>

namespace Edge {

class IpcClient : public QObject {
    Q_OBJECT

public:
    enum class State {
        Disconnected,
        Connecting,
        Connected
    };
    Q_ENUM(State)

    explicit IpcClient(const QString &socketName, QObject *parent = nullptr);
    ~IpcClient() override;

    void start();
    void stop();
    State state() const { return m_state; }
    bool isConnected() const { return m_state == State::Connected; }
    QString socketName() const { return m_socketName; }

    QString sendCommand(const QString &action, const QJsonObject &params = {});

signals:
    void stateChanged(Edge::IpcClient::State state);
    void snapshotReceived(const Edge::SystemSnapshot &snapshot);
    void busFrameReceived(const Edge::BusFrame &frame);
    void logReceived(const Edge::LogEntry &entry);
    void commandReplyReceived(const Edge::CommandReply &reply);

private slots:
    void tryConnect();
    void onConnected();
    void onDisconnected();
    void onSocketError(QLocalSocket::LocalSocketError error);
    void onReadyRead();
    void checkPendingTimeouts();

private:
    struct PendingCmd {
        QString action;
        qint64 sentAtMs = 0;
    };

    void setState(State next);
    void failAllPending(const QString &reason);

    QString m_socketName;
    QLocalSocket m_socket;
    QTimer m_reconnectTimer;
    QTimer m_timeoutTimer;
    QByteArray m_readBuffer;
    State m_state = State::Disconnected;
    bool m_running = false;
    quint64 m_cmdSeq = 0;
    QHash<QString, PendingCmd> m_pending;
};

} // namespace Edge
