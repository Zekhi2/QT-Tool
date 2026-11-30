#include "DaemonServer.h"
#include "EdgeProtocol.h"
#include "IpcClient.h"

#include <QCoreApplication>
#include <QElapsedTimer>
#include <QEventLoop>
#include <QTimer>
#include <QUuid>
#include <iostream>

namespace {

int g_failures = 0;

void expect(bool cond, const char *msg) {
    if (!cond) {
        ++g_failures;
        std::cerr << "[FAIL] " << msg << std::endl;
    }
}

bool waitUntil(const std::function<bool()> &pred, int timeoutMs = 4000) {
    QElapsedTimer timer;
    timer.start();
    while (!pred() && timer.elapsed() < timeoutMs) {
        QCoreApplication::processEvents(QEventLoop::AllEvents, 20);
    }
    return pred();
}

void testProtocolRoundTrip() {
    Edge::SystemSnapshot snap;
    snap.tsMs = 1700000000000;
    snap.hostName = QStringLiteral("t153-board");
    snap.platformTag = QStringLiteral("Linux (arm)");
    snap.cpuPercent = 37.5;
    snap.memUsedMb = 210;
    snap.memTotalMb = 512;
    snap.tempCelsius = 48.2;
    snap.fanPwmPercent = 65;
    snap.uptimeSec = 1234;
    snap.e907Alive = true;
    snap.e907JitterUs = 15.5;
    snap.config.eth0Ip = QStringLiteral("10.0.0.2");
    snap.config.can0Bitrate = 1000000;

    const QByteArray encoded = Edge::Protocol::encodeMessage(QStringLiteral("snapshot"), Edge::Protocol::toJson(snap));
    expect(encoded.endsWith('\n'), "Encoded NDJSON message must end with newline");

    QString type;
    QJsonObject body;
    expect(Edge::Protocol::decodeLine(encoded, &type, &body), "decodeLine should succeed");
    expect(type == QStringLiteral("snapshot"), "Decoded message type must be snapshot");

    const Edge::SystemSnapshot decoded = Edge::Protocol::snapshotFromJson(body);
    expect(decoded.hostName == snap.hostName, "hostName round-trip mismatch");
    expect(decoded.memTotalMb == 512, "memTotalMb round-trip mismatch");
    expect(decoded.fanPwmPercent == 65, "fanPwmPercent round-trip mismatch");
    expect(decoded.config.can0Bitrate == 1000000, "config can0Bitrate round-trip mismatch");
}

void testDaemonClientIpcAndReconnect() {
    const QString sockName = QStringLiteral("edge_test_%1").arg(QUuid::createUuid().toString(QUuid::Id128));

    Edge::DaemonServer server(sockName, 200);
    expect(server.start(), "DaemonServer must listen on unique local socket");

    Edge::IpcClient client(sockName);
    bool gotSnapshot = false;
    Edge::SystemSnapshot lastSnap;
    Edge::CommandReply lastReply;
    bool gotReply = false;

    QObject::connect(&client, &Edge::IpcClient::snapshotReceived, [&](const Edge::SystemSnapshot &s) {
        gotSnapshot = true;
        lastSnap = s;
    });
    QObject::connect(&client, &Edge::IpcClient::commandReplyReceived, [&](const Edge::CommandReply &r) {
        gotReply = true;
        lastReply = r;
    });

    client.start();
    expect(waitUntil([&]() { return client.isConnected() && gotSnapshot; }), "Client must connect and receive initial snapshot");
    expect(!lastSnap.busChannels.isEmpty(), "Initial snapshot must contain bus channels");

    // 1. Valid RPC command: toggle DO1 ON
    gotReply = false;
    client.sendCommand(QStringLiteral("toggle_do"), QJsonObject{
        {QStringLiteral("id"), QStringLiteral("DO1")},
        {QStringLiteral("state"), true},
    });
    expect(waitUntil([&]() { return gotReply; }), "Client must receive toggle_do reply");
    expect(lastReply.ok, "toggle_do should succeed");

    // 1b. PWM closed-loop command: set_pwm 80%
    gotReply = false;
    gotSnapshot = false;
    client.sendCommand(QStringLiteral("set_pwm"), QJsonObject{{QStringLiteral("percent"), 80}});
    expect(waitUntil([&]() { return gotReply && gotSnapshot; }), "Client must receive set_pwm reply and updated snapshot");
    expect(lastReply.ok && lastSnap.fanPwmPercent == 80, "set_pwm should update fanPwmPercent to 80");

    // 2. Invalid RPC command: bad IP rejected by L3 daemon
    gotReply = false;
    client.sendCommand(QStringLiteral("update_config"), QJsonObject{
        {QStringLiteral("eth0Ip"), QStringLiteral("999.999.1.1")},
        {QStringLiteral("eth0Mask"), QStringLiteral("255.255.255.0")},
        {QStringLiteral("eth0Gateway"), QStringLiteral("192.168.10.1")},
        {QStringLiteral("can0Bitrate"), 500000},
        {QStringLiteral("uart1Baud"), 115200},
        {QStringLiteral("pollIntervalMs"), 500},
    });
    expect(waitUntil([&]() { return gotReply; }), "Client must receive invalid config reply");
    expect(!lastReply.ok, "Invalid IP must be rejected by L3 daemon");

    // 3. Simulate L3 crash/stop -> client transitions to Disconnected
    server.stop();
    expect(waitUntil([&]() { return !client.isConnected(); }), "Client must detect L3 daemon disconnect");

    // 4. Restart L3 -> client auto-reconnects
    expect(server.start(), "DaemonServer must restart cleanly");
    expect(waitUntil([&]() { return client.isConnected(); }, 5000), "Client must auto-reconnect after L3 restart");

    client.stop();
    server.stop();
}

} // namespace

int main(int argc, char *argv[]) {
    QCoreApplication app(argc, argv);

    testProtocolRoundTrip();
    testDaemonClientIpcAndReconnect();

    if (g_failures > 0) {
        std::cerr << g_failures << " test(s) failed." << std::endl;
        return 1;
    }
    std::cout << "All EdgeConsole IPC & protocol tests passed." << std::endl;
    return 0;
}
