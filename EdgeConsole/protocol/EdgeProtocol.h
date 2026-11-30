#pragma once

#include <QByteArray>
#include <QJsonObject>
#include <QString>
#include <QVector>
#include <QtGlobal>

namespace Edge {

inline constexpr const char *kDefaultSocketName = "edge_console_ipc";

struct NetIfInfo {
    QString name;
    QString ip;
    bool linkUp = false;
    double rxKbps = 0.0;
    double txKbps = 0.0;
};

struct BusChannelInfo {
    QString id;
    QString protocol;
    int baudRate = 0;
    bool online = true;
    quint64 rxCount = 0;
    quint64 txCount = 0;
    quint64 errCount = 0;
};

struct DoChannelInfo {
    QString id;
    QString name;
    bool state = false;
};

struct ServiceInfo {
    QString name;
    bool running = true;
    int pid = 0;
    qint64 uptimeSec = 0;
};

struct AlarmItem {
    QString id;
    QString severity; // "WARN" | "ERROR"
    QString source;
    QString message;
    qint64 tsMs = 0;
    bool acked = false;
};

struct DeviceConfig {
    QString eth0Ip = QStringLiteral("192.168.10.50");
    QString eth0Mask = QStringLiteral("255.255.255.0");
    QString eth0Gateway = QStringLiteral("192.168.10.1");
    int can0Bitrate = 500000;
    int uart1Baud = 115200;
    int pollIntervalMs = 500;
};

struct SystemSnapshot {
    qint64 tsMs = 0;
    QString hostName;
    QString platformTag;
    double cpuPercent = 0.0;
    int memUsedMb = 0;
    int memTotalMb = 0;
    double tempCelsius = 0.0;
    int fanPwmPercent = 35;
    qint64 uptimeSec = 0;
    bool e907Alive = true;
    double e907JitterUs = 0.0;
    QVector<NetIfInfo> netInterfaces;
    QVector<BusChannelInfo> busChannels;
    QVector<DoChannelInfo> doChannels;
    QVector<ServiceInfo> services;
    QVector<AlarmItem> alarms;
    DeviceConfig config;
};

struct BusFrame {
    qint64 tsMs = 0;
    QString channelId;
    QString direction; // "RX" | "TX"
    QString frameId;
    QString payloadHex;
    int dlc = 0;
};

struct LogEntry {
    qint64 tsMs = 0;
    QString level; // "INFO" | "WARN" | "ERROR"
    QString source;
    QString message;
};

struct CommandRequest {
    QString id;
    QString action;
    QJsonObject params;
};

struct CommandReply {
    QString id;
    QString action;
    bool ok = false;
    QString message;
    QJsonObject data;
};

class Protocol {
public:
    static QByteArray encodeMessage(const QString &type, const QJsonObject &body);
    static bool decodeLine(const QByteArray &line, QString *typeOut, QJsonObject *bodyOut);

    static QJsonObject toJson(const SystemSnapshot &s);
    static SystemSnapshot snapshotFromJson(const QJsonObject &obj);

    static QJsonObject toJson(const BusFrame &f);
    static BusFrame busFrameFromJson(const QJsonObject &obj);

    static QJsonObject toJson(const LogEntry &e);
    static LogEntry logEntryFromJson(const QJsonObject &obj);

    static QJsonObject toJson(const DeviceConfig &c);
    static DeviceConfig configFromJson(const QJsonObject &obj);

    static QJsonObject toJson(const CommandRequest &req);
    static CommandRequest commandRequestFromJson(const QJsonObject &obj);

    static QJsonObject toJson(const CommandReply &rep);
    static CommandReply commandReplyFromJson(const QJsonObject &obj);
};

} // namespace Edge
