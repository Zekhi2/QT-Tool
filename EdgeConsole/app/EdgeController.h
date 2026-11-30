#pragma once

#include "EdgeModels.h"
#include "IpcClient.h"

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

namespace Edge {

class EdgeController : public QObject {
    Q_OBJECT

    Q_PROPERTY(bool connected READ connected NOTIFY connectionChanged)
    Q_PROPERTY(QString connectionStateText READ connectionStateText NOTIFY connectionChanged)
    Q_PROPERTY(QString socketName READ socketName CONSTANT)

    Q_PROPERTY(QString hostName READ hostName NOTIFY snapshotChanged)
    Q_PROPERTY(QString platformTag READ platformTag NOTIFY snapshotChanged)
    Q_PROPERTY(double cpuPercent READ cpuPercent NOTIFY snapshotChanged)
    Q_PROPERTY(int memUsedMb READ memUsedMb NOTIFY snapshotChanged)
    Q_PROPERTY(int memTotalMb READ memTotalMb NOTIFY snapshotChanged)
    Q_PROPERTY(double tempCelsius READ tempCelsius NOTIFY snapshotChanged)
    Q_PROPERTY(int fanPwmPercent READ fanPwmPercent NOTIFY snapshotChanged)
    Q_PROPERTY(QString uptimeText READ uptimeText NOTIFY snapshotChanged)
    Q_PROPERTY(bool e907Alive READ e907Alive NOTIFY snapshotChanged)
    Q_PROPERTY(double e907JitterUs READ e907JitterUs NOTIFY snapshotChanged)

    Q_PROPERTY(QVariantList cpuHistory READ cpuHistory NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantList tempHistory READ tempHistory NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantList netInterfaces READ netInterfaces NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantList busChannels READ busChannels NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantList doChannels READ doChannels NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantList services READ services NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantList alarms READ alarms NOTIFY snapshotChanged)
    Q_PROPERTY(int unackedAlarmCount READ unackedAlarmCount NOTIFY snapshotChanged)
    Q_PROPERTY(QVariantMap config READ config NOTIFY snapshotChanged)

    Q_PROPERTY(QObject *busFrameModel READ busFrameModel CONSTANT)
    Q_PROPERTY(QObject *logModel READ logModel CONSTANT)

    Q_PROPERTY(QString busChannelFilter READ busChannelFilter WRITE setBusChannelFilter NOTIFY filtersChanged)
    Q_PROPERTY(bool busPaused READ busPaused WRITE setBusPaused NOTIFY filtersChanged)
    Q_PROPERTY(QString logLevelFilter READ logLevelFilter WRITE setLogLevelFilter NOTIFY filtersChanged)
    Q_PROPERTY(QString logKeyword READ logKeyword WRITE setLogKeyword NOTIFY filtersChanged)
    Q_PROPERTY(bool logPaused READ logPaused WRITE setLogPaused NOTIFY filtersChanged)

public:
    explicit EdgeController(const QString &socketName, QObject *parent = nullptr);

    void start();

    bool connected() const;
    QString connectionStateText() const;
    QString socketName() const { return m_client.socketName(); }

    QString hostName() const { return m_snapshot.hostName; }
    QString platformTag() const { return m_snapshot.platformTag; }
    double cpuPercent() const { return m_snapshot.cpuPercent; }
    int memUsedMb() const { return m_snapshot.memUsedMb; }
    int memTotalMb() const { return m_snapshot.memTotalMb; }
    double tempCelsius() const { return m_snapshot.tempCelsius; }
    int fanPwmPercent() const { return m_snapshot.fanPwmPercent; }
    QString uptimeText() const;
    bool e907Alive() const { return m_snapshot.e907Alive; }
    double e907JitterUs() const { return m_snapshot.e907JitterUs; }

    QVariantList cpuHistory() const { return m_cpuHistory; }
    QVariantList tempHistory() const { return m_tempHistory; }
    QVariantList netInterfaces() const { return m_netInterfaces; }
    QVariantList busChannels() const { return m_busChannels; }
    QVariantList doChannels() const { return m_doChannels; }
    QVariantList services() const { return m_services; }
    QVariantList alarms() const { return m_alarms; }
    int unackedAlarmCount() const { return m_unackedAlarmCount; }
    QVariantMap config() const { return m_config; }

    QObject *busFrameModel() { return &m_busFilter; }
    QObject *logModel() { return &m_logFilter; }

    QString busChannelFilter() const { return m_busChannelFilter; }
    void setBusChannelFilter(const QString &value);
    bool busPaused() const { return m_busPaused; }
    void setBusPaused(bool value);
    QString logLevelFilter() const { return m_logLevelFilter; }
    void setLogLevelFilter(const QString &value);
    QString logKeyword() const { return m_logKeyword; }
    void setLogKeyword(const QString &value);
    bool logPaused() const { return m_logPaused; }
    void setLogPaused(bool value);

    Q_INVOKABLE void toggleDo(const QString &id, bool state);
    Q_INVOKABLE void setFanPwm(int percent);
    Q_INVOKABLE void setPollInterval(int ms);
    Q_INVOKABLE void sendTestFrame(const QString &channelId, const QString &payloadHex);
    Q_INVOKABLE void ackAlarm(const QString &id);
    Q_INVOKABLE void toggleService(const QString &name, bool running);
    Q_INVOKABLE void updateConfig(const QString &ip, const QString &mask, const QString &gateway,
                                  int can0Bitrate, int uart1Baud, int pollIntervalMs);
    Q_INVOKABLE void injectFault(const QString &kind);
    Q_INVOKABLE void rebootDevice();
    Q_INVOKABLE void clearBusFrames();
    Q_INVOKABLE void clearLogs();
    Q_INVOKABLE void exportLogs();

signals:
    void connectionChanged();
    void snapshotChanged();
    void filtersChanged();
    void toastRequested(const QString &message, const QString &tone);

private slots:
    void onClientStateChanged(Edge::IpcClient::State state);
    void onSnapshotReceived(const Edge::SystemSnapshot &snapshot);
    void onBusFrameReceived(const Edge::BusFrame &frame);
    void onLogReceived(const Edge::LogEntry &entry);
    void onCommandReply(const Edge::CommandReply &reply);

private:
    IpcClient m_client;
    SystemSnapshot m_snapshot;
    bool m_wasEverConnected = false;

    QVariantList m_cpuHistory;
    QVariantList m_tempHistory;
    QVariantList m_netInterfaces;
    QVariantList m_busChannels;
    QVariantList m_doChannels;
    QVariantList m_services;
    QVariantList m_alarms;
    int m_unackedAlarmCount = 0;
    QVariantMap m_config;

    BusFrameModel m_busSource;
    BusFrameFilterModel m_busFilter;
    LogModel m_logSource;
    LogFilterModel m_logFilter;

    QString m_busChannelFilter = QStringLiteral("ALL");
    bool m_busPaused = false;
    QString m_logLevelFilter = QStringLiteral("ALL");
    QString m_logKeyword;
    bool m_logPaused = false;
};

} // namespace Edge
