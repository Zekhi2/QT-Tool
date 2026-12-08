#pragma once

#include "EdgeProtocol.h"

#include <QByteArray>
#include <QHash>
#include <QObject>
#include <QSocketNotifier>
#include <QString>

namespace Edge {

class HardwareBusManager : public QObject {
    Q_OBJECT

public:
    enum class BusMode {
        Auto,
        Simulated,
        Hardware
    };

    explicit HardwareBusManager(QObject *parent = nullptr);
    ~HardwareBusManager() override;

    static BusMode parseMode(const QString &text);
    static bool parseHexPayload(const QString &hexText, QByteArray *outBytes);
    static QString formatHexPayload(const QByteArray &bytes);
    static bool parseCanId(const QString &idText, quint32 *outId);

    void setMode(BusMode mode) { m_mode = mode; }
    BusMode mode() const { return m_mode; }

    bool openCanChannel(const QString &channelId);
    bool openUartChannel(const QString &channelId, const QString &devicePath, int baudRate);
    bool sendFrame(const QString &channelId, quint32 canId, const QByteArray &payload, QString *errOut);
    bool isHardwareBacked(const QString &channelId) const;
    void closeAll();

signals:
    void frameReceived(const Edge::BusFrame &frame);
    void busError(const QString &channelId, const QString &message);

private:
    struct ChannelHandle {
        enum Kind { CanSocket, UartFd };
        Kind kind = CanSocket;
        int fd = -1;
        QString channelId;
        QString devicePath;
        QSocketNotifier *notifier = nullptr;
    };

    void closeChannel(const QString &channelId);
    void onSocketReadable(const QString &channelId);

    BusMode m_mode = BusMode::Auto;
    QHash<QString, ChannelHandle> m_channels;
};

} // namespace Edge
