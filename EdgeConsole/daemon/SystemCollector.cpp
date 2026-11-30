#include "SystemCollector.h"

#include <QDateTime>
#include <QFile>
#include <QHostInfo>
#include <QNetworkInterface>
#include <QRandomGenerator>
#include <QRegularExpression>
#include <QSysInfo>
#include <QTextStream>
#include <QtMath>

#ifdef Q_OS_WIN
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#endif

namespace Edge {

SystemCollector::SystemCollector() {
    m_uptimeTimer.start();
    sampleCpuPercent();
}

HostMetrics SystemCollector::sample(const DeviceConfig &cfg, bool thermalFaultActive, int fanPwmPercent) {
    ++m_tick;

    HostMetrics m;
    m.hostName = QHostInfo::localHostName();
#if defined(Q_OS_LINUX)
    m.platformTag = QStringLiteral("Linux (%1)").arg(QSysInfo::currentCpuArchitecture());
#elif defined(Q_OS_WIN)
    m.platformTag = QStringLiteral("Windows Host (T153 Sim)");
#else
    m.platformTag = QSysInfo::prettyProductName();
#endif
    m.cpuPercent = sampleCpuPercent();
    sampleMemory(&m.memUsedMb, &m.memTotalMb);
    m.tempCelsius = sampleTemperature(m.cpuPercent, thermalFaultActive, fanPwmPercent);
    m.uptimeSec = m_uptimeTimer.elapsed() / 1000;
    m.netInterfaces = sampleNetworks(cfg);
    return m;
}

double SystemCollector::sampleCpuPercent() {
#if defined(Q_OS_WIN)
    FILETIME idleTime{};
    FILETIME kernelTime{};
    FILETIME userTime{};
    if (!GetSystemTimes(&idleTime, &kernelTime, &userTime)) {
        return 0.0;
    }
    auto toU64 = [](const FILETIME &ft) -> quint64 {
        return (static_cast<quint64>(ft.dwHighDateTime) << 32) | ft.dwLowDateTime;
    };
    const quint64 idle = toU64(idleTime);
    const quint64 total = toU64(kernelTime) + toU64(userTime);
    if (!m_hasCpuBaseline) {
        m_prevIdle = idle;
        m_prevTotal = total;
        m_hasCpuBaseline = true;
        return 12.0;
    }
    const quint64 deltaIdle = idle - m_prevIdle;
    const quint64 deltaTotal = total - m_prevTotal;
    m_prevIdle = idle;
    m_prevTotal = total;
    if (deltaTotal == 0) {
        return 0.0;
    }
    const double usage = 100.0 * (1.0 - static_cast<double>(deltaIdle) / static_cast<double>(deltaTotal));
    return qBound(0.0, usage, 100.0);
#elif defined(Q_OS_LINUX)
    QFile file(QStringLiteral("/proc/stat"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return 0.0;
    }
    const QString line = QString::fromLatin1(file.readLine());
    const QStringList parts = line.simplified().split(QLatin1Char(' '));
    if (parts.size() < 5 || parts.first() != QStringLiteral("cpu")) {
        return 0.0;
    }
    quint64 total = 0;
    for (int i = 1; i < parts.size(); ++i) {
        total += parts.at(i).toULongLong();
    }
    const quint64 idle = parts.at(4).toULongLong() + (parts.size() > 5 ? parts.at(5).toULongLong() : 0);
    if (!m_hasCpuBaseline) {
        m_prevIdle = idle;
        m_prevTotal = total;
        m_hasCpuBaseline = true;
        return 10.0;
    }
    const quint64 deltaIdle = idle - m_prevIdle;
    const quint64 deltaTotal = total - m_prevTotal;
    m_prevIdle = idle;
    m_prevTotal = total;
    if (deltaTotal == 0) {
        return 0.0;
    }
    const double usage = 100.0 * (1.0 - static_cast<double>(deltaIdle) / static_cast<double>(deltaTotal));
    return qBound(0.0, usage, 100.0);
#else
    return 15.0;
#endif
}

void SystemCollector::sampleMemory(int *usedMb, int *totalMb) {
#if defined(Q_OS_WIN)
    MEMORYSTATUSEX st{};
    st.dwLength = sizeof(st);
    if (GlobalMemoryStatusEx(&st)) {
        const qint64 total = static_cast<qint64>(st.ullTotalPhys / (1024ULL * 1024ULL));
        const qint64 avail = static_cast<qint64>(st.ullAvailPhys / (1024ULL * 1024ULL));
        *totalMb = static_cast<int>(total);
        *usedMb = static_cast<int>(qMax<qint64>(0, total - avail));
        return;
    }
#elif defined(Q_OS_LINUX)
    QFile file(QStringLiteral("/proc/meminfo"));
    if (file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        qint64 totalKb = 0;
        qint64 availKb = 0;
        QTextStream in(&file);
        while (!in.atEnd()) {
            const QString line = in.readLine();
            if (line.startsWith(QStringLiteral("MemTotal:"))) {
                totalKb = line.simplified().split(QLatin1Char(' ')).value(1).toLongLong();
            } else if (line.startsWith(QStringLiteral("MemAvailable:"))) {
                availKb = line.simplified().split(QLatin1Char(' ')).value(1).toLongLong();
            }
        }
        if (totalKb > 0) {
            *totalMb = static_cast<int>(totalKb / 1024);
            *usedMb = static_cast<int>(qMax<qint64>(0, totalKb - availKb) / 1024);
            return;
        }
    }
#endif
    *totalMb = 512;
    *usedMb = 184;
}

double SystemCollector::sampleTemperature(double cpuPercent, bool faultActive, int fanPwmPercent) {
    const double coolingDelta = (35 - qBound(0, fanPwmPercent, 100)) * 0.14;
    if (faultActive) {
        return 82.4 + coolingDelta * 0.3 + (QRandomGenerator::global()->bounded(20) * 0.1);
    }
#if defined(Q_OS_LINUX)
    QFile thermal(QStringLiteral("/sys/class/thermal/thermal_zone0/temp"));
    if (thermal.open(QIODevice::ReadOnly | QIODevice::Text)) {
        bool ok = false;
        const double milli = QString::fromLatin1(thermal.readAll()).trimmed().toDouble(&ok);
        if (ok && milli > 0.0) {
            return milli > 200.0 ? (milli / 1000.0) : milli;
        }
    }
#endif
    const double wave = qSin(static_cast<double>(m_tick) * 0.25) * 1.2;
    return qMax(26.0, 41.5 + cpuPercent * 0.22 + wave + coolingDelta);
}

QVector<NetIfInfo> SystemCollector::sampleNetworks(const DeviceConfig &cfg) {
#if defined(Q_OS_LINUX)
    QHash<QString, QString> ipv4ByIface;
    QHash<QString, bool> upByIface;
    for (const QNetworkInterface &iface : QNetworkInterface::allInterfaces()) {
        const QString name = iface.name();
        if (name == QStringLiteral("lo")) {
            continue;
        }
        const auto flags = iface.flags();
        upByIface.insert(name, flags.testFlag(QNetworkInterface::IsUp) && flags.testFlag(QNetworkInterface::IsRunning));
        for (const QNetworkAddressEntry &entry : iface.addressEntries()) {
            if (entry.ip().protocol() == QAbstractSocket::IPv4Protocol) {
                ipv4ByIface.insert(name, entry.ip().toString());
                break;
            }
        }
    }

    QFile netDev(QStringLiteral("/proc/net/dev"));
    if (netDev.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QVector<NetIfInfo> realList;
        const qint64 nowMs = QDateTime::currentMSecsSinceEpoch();
        QTextStream in(&netDev);
        while (!in.atEnd()) {
            const QString line = in.readLine().trimmed();
            const int colon = line.indexOf(QLatin1Char(':'));
            if (colon <= 0) {
                continue;
            }
            const QString ifaceName = line.left(colon).trimmed();
            if (ifaceName == QStringLiteral("lo")) {
                continue;
            }
            const QStringList cols = line.mid(colon + 1).simplified().split(QLatin1Char(' '), Qt::SkipEmptyParts);
            if (cols.size() < 9) {
                continue;
            }
            const quint64 rxBytes = cols.at(0).toULongLong();
            const quint64 txBytes = cols.at(8).toULongLong();

            double rxKbps = 0.0;
            double txKbps = 0.0;
            if (m_prevNetSamples.contains(ifaceName)) {
                const NetSample prev = m_prevNetSamples.value(ifaceName);
                const qint64 dtMs = nowMs - prev.tsMs;
                if (dtMs > 0) {
                    const double dtSec = static_cast<double>(dtMs) / 1000.0;
                    if (rxBytes >= prev.rxBytes) {
                        rxKbps = static_cast<double>(rxBytes - prev.rxBytes) / 1024.0 / dtSec;
                    }
                    if (txBytes >= prev.txBytes) {
                        txKbps = static_cast<double>(txBytes - prev.txBytes) / 1024.0 / dtSec;
                    }
                }
            }
            m_prevNetSamples.insert(ifaceName, NetSample{rxBytes, txBytes, nowMs});

            bool linkUp = upByIface.value(ifaceName, false);
            QFile operFile(QStringLiteral("/sys/class/net/%1/operstate").arg(ifaceName));
            if (operFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
                const QString st = QString::fromLatin1(operFile.readAll()).trimmed();
                if (st == QStringLiteral("up")) {
                    linkUp = true;
                } else if (st == QStringLiteral("down")) {
                    linkUp = false;
                }
            }

            NetIfInfo info;
            info.name = ifaceName;
            info.ip = ipv4ByIface.value(ifaceName, QStringLiteral("0.0.0.0"));
            info.linkUp = linkUp;
            info.rxKbps = rxKbps;
            info.txKbps = txKbps;
            realList.append(info);
            if (realList.size() >= 4) {
                break;
            }
        }
        if (!realList.isEmpty()) {
            return realList;
        }
    }
#endif
    const double jitter = static_cast<double>(QRandomGenerator::global()->bounded(180)) * 0.1;
    return {
        NetIfInfo{QStringLiteral("eth0"), cfg.eth0Ip, true, 128.4 + jitter, 64.2 + jitter * 0.6},
        NetIfInfo{QStringLiteral("eth1"), QStringLiteral("10.0.20.11"), true, 42.1 + jitter * 0.4, 38.5 + jitter * 0.3},
        NetIfInfo{QStringLiteral("eth2"), QStringLiteral("0.0.0.0"), false, 0.0, 0.0},
    };
}

} // namespace Edge
