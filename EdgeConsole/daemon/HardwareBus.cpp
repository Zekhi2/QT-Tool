#include "HardwareBus.h"

#include <QDateTime>
#include <QRegularExpression>

#ifdef Q_OS_LINUX
#include <cerrno>
#include <cstring>
#include <fcntl.h>
#include <linux/can.h>
#include <linux/can/raw.h>
#include <net/if.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <termios.h>
#include <unistd.h>
#endif

namespace Edge {

namespace {

#ifdef Q_OS_LINUX
speed_t toTermiosBaud(int baud) {
    switch (baud) {
    case 9600: return B9600;
    case 19200: return B19200;
    case 38400: return B38400;
    case 57600: return B57600;
    case 115200: return B115200;
    case 230400: return B230400;
    case 460800: return B460800;
    case 921600: return B921600;
    default: return B115200;
    }
}
#endif

} // namespace

HardwareBusManager::HardwareBusManager(QObject *parent)
    : QObject(parent) {}

HardwareBusManager::~HardwareBusManager() {
    closeAll();
}

HardwareBusManager::BusMode HardwareBusManager::parseMode(const QString &text) {
    const QString norm = text.trimmed().toLower();
    if (norm == QStringLiteral("sim") || norm == QStringLiteral("simulated")) {
        return BusMode::Simulated;
    }
    if (norm == QStringLiteral("hw") || norm == QStringLiteral("hardware")) {
        return BusMode::Hardware;
    }
    return BusMode::Auto;
}

bool HardwareBusManager::parseHexPayload(const QString &hexText, QByteArray *outBytes) {
    if (!outBytes) return false;
    outBytes->clear();

    QString cleaned = hexText.trimmed();
    if (cleaned.isEmpty()) return false;

    const QStringList tokens = cleaned.split(QRegularExpression(QStringLiteral("[\\s,:;-]+")), Qt::SkipEmptyParts);
    if (tokens.size() > 1) {
        QByteArray buf;
        buf.reserve(tokens.size());
        for (const QString &tok : tokens) {
            QString t = tok;
            if (t.startsWith(QStringLiteral("0x"), Qt::CaseInsensitive)) {
                t = t.mid(2);
            }
            if (t.isEmpty() || t.size() > 2) return false;
            bool ok = false;
            const uint val = t.toUInt(&ok, 16);
            if (!ok || val > 0xFFu) return false;
            buf.append(static_cast<char>(val & 0xFFu));
        }
        *outBytes = buf;
        return !outBytes->isEmpty();
    }

    QString single = tokens.first();
    if (single.startsWith(QStringLiteral("0x"), Qt::CaseInsensitive)) {
        single = single.mid(2);
    }
    if (single.isEmpty() || (single.size() % 2) != 0) return false;

    QByteArray buf;
    buf.reserve(single.size() / 2);
    for (int i = 0; i < single.size(); i += 2) {
        bool ok = false;
        const uint val = single.mid(i, 2).toUInt(&ok, 16);
        if (!ok || val > 0xFFu) return false;
        buf.append(static_cast<char>(val & 0xFFu));
    }
    *outBytes = buf;
    return !outBytes->isEmpty();
}

QString HardwareBusManager::formatHexPayload(const QByteArray &bytes) {
    QStringList parts;
    parts.reserve(bytes.size());
    for (char c : bytes) {
        parts.append(QStringLiteral("%1").arg(static_cast<uint>(static_cast<unsigned char>(c)), 2, 16, QLatin1Char('0')).toUpper());
    }
    return parts.join(QLatin1Char(' '));
}

bool HardwareBusManager::parseCanId(const QString &idText, quint32 *outId) {
    if (!outId) return false;
    QString s = idText.trimmed();
    if (s.isEmpty()) return false;
    int base = 10;
    if (s.startsWith(QStringLiteral("0x"), Qt::CaseInsensitive)) {
        s = s.mid(2);
        base = 16;
    } else if (s.contains(QRegularExpression(QStringLiteral("[A-Fa-f]")))) {
        base = 16;
    }
    bool ok = false;
    const quint32 val = s.toUInt(&ok, base);
    if (!ok || val > 0x1FFFFFFFu) return false;
    *outId = val;
    return true;
}

bool HardwareBusManager::openCanChannel(const QString &channelId) {
    if (m_mode == BusMode::Simulated || channelId.trimmed().isEmpty()) {
        return false;
    }
    closeChannel(channelId);

#ifdef Q_OS_LINUX
    const int sock = ::socket(PF_CAN, SOCK_RAW, CAN_RAW);
    if (sock < 0) {
        if (m_mode == BusMode::Hardware) {
            emit busError(channelId, QStringLiteral("socket(PF_CAN) failed: %1").arg(QString::fromLocal8Bit(std::strerror(errno))));
        }
        return false;
    }

    const QByteArray ifName = channelId.toLocal8Bit();
    const unsigned int ifIndex = ::if_nametoindex(ifName.constData());
    if (ifIndex == 0) {
        ::close(sock);
        if (m_mode == BusMode::Hardware) {
            emit busError(channelId, QStringLiteral("CAN interface not found: %1").arg(channelId));
        }
        return false;
    }

    struct sockaddr_can addr {};
    addr.can_family = AF_CAN;
    addr.can_ifindex = static_cast<int>(ifIndex);
    if (::bind(sock, reinterpret_cast<struct sockaddr *>(&addr), sizeof(addr)) < 0) {
        const QString err = QString::fromLocal8Bit(std::strerror(errno));
        ::close(sock);
        emit busError(channelId, QStringLiteral("bind(%1) failed: %2").arg(channelId, err));
        return false;
    }

    const int flags = ::fcntl(sock, F_GETFL, 0);
    if (flags >= 0) {
        ::fcntl(sock, F_SETFL, flags | O_NONBLOCK);
    }

    ChannelHandle handle;
    handle.kind = ChannelHandle::CanSocket;
    handle.fd = sock;
    handle.channelId = channelId;
    handle.notifier = new QSocketNotifier(sock, QSocketNotifier::Read, this);
    connect(handle.notifier, &QSocketNotifier::activated, this, [this, channelId]() {
        onSocketReadable(channelId);
    });
    m_channels.insert(channelId, handle);
    return true;
#else
    if (m_mode == BusMode::Hardware) {
        emit busError(channelId, QStringLiteral("SocketCAN requires Linux"));
    }
    return false;
#endif
}

bool HardwareBusManager::openUartChannel(const QString &channelId, const QString &devicePath, int baudRate) {
    if (m_mode == BusMode::Simulated || channelId.trimmed().isEmpty() || devicePath.trimmed().isEmpty()) {
        return false;
    }
    closeChannel(channelId);

#ifdef Q_OS_LINUX
    const QByteArray devBytes = devicePath.toLocal8Bit();
    const int fd = ::open(devBytes.constData(), O_RDWR | O_NOCTTY | O_NONBLOCK);
    if (fd < 0) {
        if (m_mode == BusMode::Hardware) {
            emit busError(channelId, QStringLiteral("open(%1) failed: %2").arg(devicePath, QString::fromLocal8Bit(std::strerror(errno))));
        }
        return false;
    }

    struct termios tty {};
    if (::tcgetattr(fd, &tty) != 0) {
        const QString err = QString::fromLocal8Bit(std::strerror(errno));
        ::close(fd);
        emit busError(channelId, QStringLiteral("tcgetattr(%1) failed: %2").arg(devicePath, err));
        return false;
    }

    ::cfmakeraw(&tty);
    tty.c_cflag |= (CLOCAL | CREAD);
    tty.c_cflag &= ~static_cast<tcflag_t>(CSIZE | PARENB | CSTOPB);
    tty.c_cflag |= CS8;
    tty.c_cc[VMIN] = 0;
    tty.c_cc[VTIME] = 0;

    const speed_t spd = toTermiosBaud(baudRate);
    ::cfsetispeed(&tty, spd);
    ::cfsetospeed(&tty, spd);
    if (::tcsetattr(fd, TCSANOW, &tty) != 0) {
        const QString err = QString::fromLocal8Bit(std::strerror(errno));
        ::close(fd);
        emit busError(channelId, QStringLiteral("tcsetattr(%1) failed: %2").arg(devicePath, err));
        return false;
    }

    ChannelHandle handle;
    handle.kind = ChannelHandle::UartFd;
    handle.fd = fd;
    handle.channelId = channelId;
    handle.devicePath = devicePath;
    handle.notifier = new QSocketNotifier(fd, QSocketNotifier::Read, this);
    connect(handle.notifier, &QSocketNotifier::activated, this, [this, channelId]() {
        onSocketReadable(channelId);
    });
    m_channels.insert(channelId, handle);
    return true;
#else
    Q_UNUSED(devicePath);
    Q_UNUSED(baudRate);
    if (m_mode == BusMode::Hardware) {
        emit busError(channelId, QStringLiteral("termios UART requires Linux"));
    }
    return false;
#endif
}

bool HardwareBusManager::sendFrame(const QString &channelId, quint32 canId, const QByteArray &payload, QString *errOut) {
    if (!m_channels.contains(channelId)) {
        if (errOut) *errOut = QStringLiteral("Channel %1 is not hardware-backed").arg(channelId);
        return false;
    }

#ifdef Q_OS_LINUX
    const ChannelHandle &handle = m_channels[channelId];
    if (handle.kind == ChannelHandle::CanSocket) {
        struct can_frame frame {};
        frame.can_id = (canId > 0x7FFu) ? ((canId & CAN_EFF_MASK) | CAN_EFF_FLAG) : (canId & CAN_SFF_MASK);
        const int len = qMin(8, static_cast<int>(payload.size()));
        frame.can_dlc = static_cast<__u8>(len);
        if (len > 0) {
            std::memcpy(frame.data, payload.constData(), static_cast<size_t>(len));
        }
        const ssize_t written = ::write(handle.fd, &frame, sizeof(frame));
        if (written != static_cast<ssize_t>(sizeof(frame))) {
            if (errOut) *errOut = QStringLiteral("CAN write failed: %1").arg(QString::fromLocal8Bit(std::strerror(errno)));
            return false;
        }
        return true;
    }

    const ssize_t written = ::write(handle.fd, payload.constData(), static_cast<size_t>(payload.size()));
    if (written < 0) {
        if (errOut) *errOut = QStringLiteral("UART write failed: %1").arg(QString::fromLocal8Bit(std::strerror(errno)));
        return false;
    }
    return true;
#else
    Q_UNUSED(canId);
    Q_UNUSED(payload);
    if (errOut) *errOut = QStringLiteral("Hardware bus write is only supported on Linux");
    return false;
#endif
}

bool HardwareBusManager::isHardwareBacked(const QString &channelId) const {
    return m_channels.contains(channelId);
}

void HardwareBusManager::closeAll() {
    const QStringList keys = m_channels.keys();
    for (const QString &k : keys) {
        closeChannel(k);
    }
}

void HardwareBusManager::closeChannel(const QString &channelId) {
    if (!m_channels.contains(channelId)) return;
    ChannelHandle handle = m_channels.take(channelId);
    if (handle.notifier) {
        handle.notifier->setEnabled(false);
        handle.notifier->disconnect();
        handle.notifier->deleteLater();
    }
#ifdef Q_OS_LINUX
    if (handle.fd >= 0) {
        ::close(handle.fd);
    }
#endif
}

void HardwareBusManager::onSocketReadable(const QString &channelId) {
#ifdef Q_OS_LINUX
    if (!m_channels.contains(channelId)) return;
    const ChannelHandle handleCopy = m_channels.value(channelId);
    const ChannelHandle::Kind kind = handleCopy.kind;
    const int fd = handleCopy.fd;

    if (kind == ChannelHandle::CanSocket) {
        struct can_frame cf {};
        while (m_channels.contains(channelId)) {
            const ssize_t n = ::read(fd, &cf, sizeof(cf));
            if (n < 0) {
                if (errno == EAGAIN || errno == EWOULDBLOCK) break;
                emit busError(channelId, QStringLiteral("CAN read error: %1").arg(QString::fromLocal8Bit(std::strerror(errno))));
                closeChannel(channelId);
                break;
            }
            if (n != static_cast<ssize_t>(sizeof(cf))) break;

            if (cf.can_id & CAN_ERR_FLAG) {
                emit busError(channelId, QStringLiteral("CAN bus error frame (0x%1)").arg(cf.can_id & CAN_ERR_MASK, 0, 16));
                continue;
            }
            const quint32 rawId = (cf.can_id & CAN_EFF_FLAG) ? (cf.can_id & CAN_EFF_MASK) : (cf.can_id & CAN_SFF_MASK);
            const int dlc = qMin(8, static_cast<int>(cf.can_dlc));
            const QByteArray data(reinterpret_cast<const char *>(cf.data), dlc);

            BusFrame bf;
            bf.tsMs = QDateTime::currentMSecsSinceEpoch();
            bf.channelId = channelId;
            bf.direction = QStringLiteral("RX");
            bf.frameId = QStringLiteral("0x%1").arg(rawId, 3, 16, QLatin1Char('0')).toUpper();
            bf.payloadHex = formatHexPayload(data);
            bf.dlc = dlc;
            emit frameReceived(bf);
            if (!m_channels.contains(channelId)) break;
        }
        return;
    }

    char buf[256];
    while (m_channels.contains(channelId)) {
        const ssize_t n = ::read(fd, buf, sizeof(buf));
        if (n < 0) {
            if (errno == EAGAIN || errno == EWOULDBLOCK) break;
            emit busError(channelId, QStringLiteral("UART read error: %1").arg(QString::fromLocal8Bit(std::strerror(errno))));
            closeChannel(channelId);
            break;
        }
        if (n == 0) break;

        const QByteArray data(buf, static_cast<int>(n));
        BusFrame bf;
        bf.tsMs = QDateTime::currentMSecsSinceEpoch();
        bf.channelId = channelId;
        bf.direction = QStringLiteral("RX");
        bf.frameId = QStringLiteral("UART");
        bf.payloadHex = formatHexPayload(data);
        bf.dlc = data.size();
        emit frameReceived(bf);
        if (!m_channels.contains(channelId)) break;
    }
#else
    Q_UNUSED(channelId);
#endif
}

} // namespace Edge
