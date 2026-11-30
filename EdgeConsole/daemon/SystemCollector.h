#pragma once

#include "EdgeProtocol.h"

#include <QElapsedTimer>
#include <QHash>
#include <QString>
#include <QVector>

namespace Edge {

struct HostMetrics {
    QString hostName;
    QString platformTag;
    double cpuPercent = 0.0;
    int memUsedMb = 0;
    int memTotalMb = 0;
    double tempCelsius = 42.0;
    qint64 uptimeSec = 0;
    QVector<NetIfInfo> netInterfaces;
};

class SystemCollector {
public:
    SystemCollector();
    HostMetrics sample(const DeviceConfig &cfg, bool thermalFaultActive, int fanPwmPercent = 35);

private:
    double sampleCpuPercent();
    void sampleMemory(int *usedMb, int *totalMb);
    double sampleTemperature(double cpuPercent, bool faultActive, int fanPwmPercent);
    QVector<NetIfInfo> sampleNetworks(const DeviceConfig &cfg);

    struct NetSample {
        quint64 rxBytes = 0;
        quint64 txBytes = 0;
        qint64 tsMs = 0;
    };

    QElapsedTimer m_uptimeTimer;
    quint64 m_prevIdle = 0;
    quint64 m_prevTotal = 0;
    bool m_hasCpuBaseline = false;
    quint64 m_tick = 0;
    QHash<QString, NetSample> m_prevNetSamples;
};

} // namespace Edge
