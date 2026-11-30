#pragma once

#include "EdgeProtocol.h"
#include "SystemCollector.h"

#include <QHash>
#include <QLocalServer>
#include <QLocalSocket>
#include <QObject>
#include <QTimer>

namespace Edge {

class DaemonServer : public QObject {
    Q_OBJECT

public:
    explicit DaemonServer(const QString &socketName, int pollIntervalMs = 500, QObject *parent = nullptr);
    ~DaemonServer() override;

    bool start();
    void stop();
    bool isRunning() const;
    QString socketName() const { return m_socketName; }
    int clientCount() const { return m_clients.size(); }

private slots:
    void onNewConnection();
    void onClientReadyRead();
    void onClientDisconnected();
    void onTelemetryTick();
    void onBusTick();

private:
    void initDeviceState();
    SystemSnapshot buildSnapshot();
    void broadcast(const QString &type, const QJsonObject &body);
    void sendTo(QLocalSocket *socket, const QString &type, const QJsonObject &body);
    void emitLog(const QString &level, const QString &source, const QString &message);
    void handleCommand(QLocalSocket *socket, const CommandRequest &req);
    CommandReply executeCommand(const CommandRequest &req);
    void upsertAlarm(const QString &id, const QString &severity, const QString &source, const QString &message);

    QString m_socketName;
    QLocalServer m_server;
    QHash<QLocalSocket *, QByteArray> m_clients;
    QTimer m_telemetryTimer;
    QTimer m_busTimer;

    SystemCollector m_collector;
    DeviceConfig m_config;
    QVector<BusChannelInfo> m_busChannels;
    QVector<DoChannelInfo> m_doChannels;
    QVector<ServiceInfo> m_services;
    QVector<AlarmItem> m_alarms;
    QVector<LogEntry> m_recentLogs;

    bool m_thermalFault = false;
    bool m_busFault = false;
    int m_fanPwmPercent = 35;
    quint64 m_frameSeq = 0;
};

} // namespace Edge
