#include "EdgeProtocol.h"

#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonParseError>

namespace Edge {

namespace {

QJsonObject netIfToJson(const NetIfInfo &n) {
    return QJsonObject{
        {QStringLiteral("name"), n.name},
        {QStringLiteral("ip"), n.ip},
        {QStringLiteral("linkUp"), n.linkUp},
        {QStringLiteral("rxKbps"), n.rxKbps},
        {QStringLiteral("txKbps"), n.txKbps},
    };
}

NetIfInfo netIfFromJson(const QJsonObject &o) {
    NetIfInfo n;
    n.name = o.value(QStringLiteral("name")).toString();
    n.ip = o.value(QStringLiteral("ip")).toString();
    n.linkUp = o.value(QStringLiteral("linkUp")).toBool();
    n.rxKbps = o.value(QStringLiteral("rxKbps")).toDouble();
    n.txKbps = o.value(QStringLiteral("txKbps")).toDouble();
    return n;
}

QJsonObject busChToJson(const BusChannelInfo &b) {
    return QJsonObject{
        {QStringLiteral("id"), b.id},
        {QStringLiteral("protocol"), b.protocol},
        {QStringLiteral("baudRate"), b.baudRate},
        {QStringLiteral("online"), b.online},
        {QStringLiteral("rxCount"), static_cast<qint64>(b.rxCount)},
        {QStringLiteral("txCount"), static_cast<qint64>(b.txCount)},
        {QStringLiteral("errCount"), static_cast<qint64>(b.errCount)},
    };
}

BusChannelInfo busChFromJson(const QJsonObject &o) {
    BusChannelInfo b;
    b.id = o.value(QStringLiteral("id")).toString();
    b.protocol = o.value(QStringLiteral("protocol")).toString();
    b.baudRate = o.value(QStringLiteral("baudRate")).toInt();
    b.online = o.value(QStringLiteral("online")).toBool();
    b.rxCount = static_cast<quint64>(o.value(QStringLiteral("rxCount")).toInteger());
    b.txCount = static_cast<quint64>(o.value(QStringLiteral("txCount")).toInteger());
    b.errCount = static_cast<quint64>(o.value(QStringLiteral("errCount")).toInteger());
    return b;
}

QJsonObject doChToJson(const DoChannelInfo &d) {
    return QJsonObject{
        {QStringLiteral("id"), d.id},
        {QStringLiteral("name"), d.name},
        {QStringLiteral("state"), d.state},
    };
}

DoChannelInfo doChFromJson(const QJsonObject &o) {
    DoChannelInfo d;
    d.id = o.value(QStringLiteral("id")).toString();
    d.name = o.value(QStringLiteral("name")).toString();
    d.state = o.value(QStringLiteral("state")).toBool();
    return d;
}

QJsonObject serviceToJson(const ServiceInfo &s) {
    return QJsonObject{
        {QStringLiteral("name"), s.name},
        {QStringLiteral("running"), s.running},
        {QStringLiteral("pid"), s.pid},
        {QStringLiteral("uptimeSec"), s.uptimeSec},
    };
}

ServiceInfo serviceFromJson(const QJsonObject &o) {
    ServiceInfo s;
    s.name = o.value(QStringLiteral("name")).toString();
    s.running = o.value(QStringLiteral("running")).toBool();
    s.pid = o.value(QStringLiteral("pid")).toInt();
    s.uptimeSec = o.value(QStringLiteral("uptimeSec")).toInteger();
    return s;
}

QJsonObject alarmToJson(const AlarmItem &a) {
    return QJsonObject{
        {QStringLiteral("id"), a.id},
        {QStringLiteral("severity"), a.severity},
        {QStringLiteral("source"), a.source},
        {QStringLiteral("message"), a.message},
        {QStringLiteral("tsMs"), a.tsMs},
        {QStringLiteral("acked"), a.acked},
    };
}

AlarmItem alarmFromJson(const QJsonObject &o) {
    AlarmItem a;
    a.id = o.value(QStringLiteral("id")).toString();
    a.severity = o.value(QStringLiteral("severity")).toString();
    a.source = o.value(QStringLiteral("source")).toString();
    a.message = o.value(QStringLiteral("message")).toString();
    a.tsMs = o.value(QStringLiteral("tsMs")).toInteger();
    a.acked = o.value(QStringLiteral("acked")).toBool();
    return a;
}

} // namespace

QByteArray Protocol::encodeMessage(const QString &type, const QJsonObject &body) {
    QJsonObject env;
    env.insert(QStringLiteral("type"), type);
    env.insert(QStringLiteral("ts"), QDateTime::currentMSecsSinceEpoch());
    env.insert(QStringLiteral("body"), body);
    QByteArray line = QJsonDocument(env).toJson(QJsonDocument::Compact);
    line.append('\n');
    return line;
}

bool Protocol::decodeLine(const QByteArray &line, QString *typeOut, QJsonObject *bodyOut) {
    const QByteArray trimmed = line.trimmed();
    if (trimmed.isEmpty()) {
        return false;
    }
    QJsonParseError err;
    const QJsonDocument doc = QJsonDocument::fromJson(trimmed, &err);
    if (err.error != QJsonParseError::NoError || !doc.isObject()) {
        return false;
    }
    const QJsonObject env = doc.object();
    const QString type = env.value(QStringLiteral("type")).toString();
    if (type.isEmpty()) {
        return false;
    }
    if (typeOut) {
        *typeOut = type;
    }
    if (bodyOut) {
        *bodyOut = env.value(QStringLiteral("body")).toObject();
    }
    return true;
}

QJsonObject Protocol::toJson(const DeviceConfig &c) {
    return QJsonObject{
        {QStringLiteral("eth0Ip"), c.eth0Ip},
        {QStringLiteral("eth0Mask"), c.eth0Mask},
        {QStringLiteral("eth0Gateway"), c.eth0Gateway},
        {QStringLiteral("can0Bitrate"), c.can0Bitrate},
        {QStringLiteral("uart1Baud"), c.uart1Baud},
        {QStringLiteral("pollIntervalMs"), c.pollIntervalMs},
    };
}

DeviceConfig Protocol::configFromJson(const QJsonObject &obj) {
    DeviceConfig c;
    c.eth0Ip = obj.value(QStringLiteral("eth0Ip")).toString(c.eth0Ip);
    c.eth0Mask = obj.value(QStringLiteral("eth0Mask")).toString(c.eth0Mask);
    c.eth0Gateway = obj.value(QStringLiteral("eth0Gateway")).toString(c.eth0Gateway);
    c.can0Bitrate = obj.value(QStringLiteral("can0Bitrate")).toInt(c.can0Bitrate);
    c.uart1Baud = obj.value(QStringLiteral("uart1Baud")).toInt(c.uart1Baud);
    c.pollIntervalMs = obj.value(QStringLiteral("pollIntervalMs")).toInt(c.pollIntervalMs);
    return c;
}

QJsonObject Protocol::toJson(const SystemSnapshot &s) {
    QJsonArray nets;
    for (const auto &n : s.netInterfaces) nets.append(netIfToJson(n));
    QJsonArray buses;
    for (const auto &b : s.busChannels) buses.append(busChToJson(b));
    QJsonArray dos;
    for (const auto &d : s.doChannels) dos.append(doChToJson(d));
    QJsonArray svcs;
    for (const auto &sv : s.services) svcs.append(serviceToJson(sv));
    QJsonArray alarms;
    for (const auto &a : s.alarms) alarms.append(alarmToJson(a));

    return QJsonObject{
        {QStringLiteral("tsMs"), s.tsMs},
        {QStringLiteral("hostName"), s.hostName},
        {QStringLiteral("platformTag"), s.platformTag},
        {QStringLiteral("cpuPercent"), s.cpuPercent},
        {QStringLiteral("memUsedMb"), s.memUsedMb},
        {QStringLiteral("memTotalMb"), s.memTotalMb},
        {QStringLiteral("tempCelsius"), s.tempCelsius},
        {QStringLiteral("fanPwmPercent"), s.fanPwmPercent},
        {QStringLiteral("uptimeSec"), s.uptimeSec},
        {QStringLiteral("e907Alive"), s.e907Alive},
        {QStringLiteral("e907JitterUs"), s.e907JitterUs},
        {QStringLiteral("netInterfaces"), nets},
        {QStringLiteral("busChannels"), buses},
        {QStringLiteral("doChannels"), dos},
        {QStringLiteral("services"), svcs},
        {QStringLiteral("alarms"), alarms},
        {QStringLiteral("config"), toJson(s.config)},
    };
}

SystemSnapshot Protocol::snapshotFromJson(const QJsonObject &obj) {
    SystemSnapshot s;
    s.tsMs = obj.value(QStringLiteral("tsMs")).toInteger();
    s.hostName = obj.value(QStringLiteral("hostName")).toString();
    s.platformTag = obj.value(QStringLiteral("platformTag")).toString();
    s.cpuPercent = obj.value(QStringLiteral("cpuPercent")).toDouble();
    s.memUsedMb = obj.value(QStringLiteral("memUsedMb")).toInt();
    s.memTotalMb = obj.value(QStringLiteral("memTotalMb")).toInt();
    s.tempCelsius = obj.value(QStringLiteral("tempCelsius")).toDouble();
    s.fanPwmPercent = obj.value(QStringLiteral("fanPwmPercent")).toInt(35);
    s.uptimeSec = obj.value(QStringLiteral("uptimeSec")).toInteger();
    s.e907Alive = obj.value(QStringLiteral("e907Alive")).toBool(true);
    s.e907JitterUs = obj.value(QStringLiteral("e907JitterUs")).toDouble();

    for (const auto &v : obj.value(QStringLiteral("netInterfaces")).toArray()) {
        s.netInterfaces.append(netIfFromJson(v.toObject()));
    }
    for (const auto &v : obj.value(QStringLiteral("busChannels")).toArray()) {
        s.busChannels.append(busChFromJson(v.toObject()));
    }
    for (const auto &v : obj.value(QStringLiteral("doChannels")).toArray()) {
        s.doChannels.append(doChFromJson(v.toObject()));
    }
    for (const auto &v : obj.value(QStringLiteral("services")).toArray()) {
        s.services.append(serviceFromJson(v.toObject()));
    }
    for (const auto &v : obj.value(QStringLiteral("alarms")).toArray()) {
        s.alarms.append(alarmFromJson(v.toObject()));
    }
    s.config = configFromJson(obj.value(QStringLiteral("config")).toObject());
    return s;
}

QJsonObject Protocol::toJson(const BusFrame &f) {
    return QJsonObject{
        {QStringLiteral("tsMs"), f.tsMs},
        {QStringLiteral("channelId"), f.channelId},
        {QStringLiteral("direction"), f.direction},
        {QStringLiteral("frameId"), f.frameId},
        {QStringLiteral("payloadHex"), f.payloadHex},
        {QStringLiteral("dlc"), f.dlc},
    };
}

BusFrame Protocol::busFrameFromJson(const QJsonObject &obj) {
    BusFrame f;
    f.tsMs = obj.value(QStringLiteral("tsMs")).toInteger();
    f.channelId = obj.value(QStringLiteral("channelId")).toString();
    f.direction = obj.value(QStringLiteral("direction")).toString();
    f.frameId = obj.value(QStringLiteral("frameId")).toString();
    f.payloadHex = obj.value(QStringLiteral("payloadHex")).toString();
    f.dlc = obj.value(QStringLiteral("dlc")).toInt();
    return f;
}

QJsonObject Protocol::toJson(const LogEntry &e) {
    return QJsonObject{
        {QStringLiteral("tsMs"), e.tsMs},
        {QStringLiteral("level"), e.level},
        {QStringLiteral("source"), e.source},
        {QStringLiteral("message"), e.message},
    };
}

LogEntry Protocol::logEntryFromJson(const QJsonObject &obj) {
    LogEntry e;
    e.tsMs = obj.value(QStringLiteral("tsMs")).toInteger();
    e.level = obj.value(QStringLiteral("level")).toString();
    e.source = obj.value(QStringLiteral("source")).toString();
    e.message = obj.value(QStringLiteral("message")).toString();
    return e;
}

QJsonObject Protocol::toJson(const CommandRequest &req) {
    return QJsonObject{
        {QStringLiteral("id"), req.id},
        {QStringLiteral("action"), req.action},
        {QStringLiteral("params"), req.params},
    };
}

CommandRequest Protocol::commandRequestFromJson(const QJsonObject &obj) {
    CommandRequest r;
    r.id = obj.value(QStringLiteral("id")).toString();
    r.action = obj.value(QStringLiteral("action")).toString();
    r.params = obj.value(QStringLiteral("params")).toObject();
    return r;
}

QJsonObject Protocol::toJson(const CommandReply &rep) {
    return QJsonObject{
        {QStringLiteral("id"), rep.id},
        {QStringLiteral("action"), rep.action},
        {QStringLiteral("ok"), rep.ok},
        {QStringLiteral("message"), rep.message},
        {QStringLiteral("data"), rep.data},
    };
}

CommandReply Protocol::commandReplyFromJson(const QJsonObject &obj) {
    CommandReply r;
    r.id = obj.value(QStringLiteral("id")).toString();
    r.action = obj.value(QStringLiteral("action")).toString();
    r.ok = obj.value(QStringLiteral("ok")).toBool();
    r.message = obj.value(QStringLiteral("message")).toString();
    r.data = obj.value(QStringLiteral("data")).toObject();
    return r;
}

} // namespace Edge
