#include "DaemonServer.h"
#include "EdgeProtocol.h"

#include <QCommandLineOption>
#include <QCommandLineParser>
#include <QCoreApplication>
#include <QTextStream>

int main(int argc, char *argv[]) {
    QCoreApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("edge_daemon"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));

    QCommandLineParser parser;
    parser.addHelpOption();
    parser.addVersionOption();

    QCommandLineOption socketOpt(
        {QStringLiteral("s"), QStringLiteral("socket")},
        QStringLiteral("Local IPC socket name"),
        QStringLiteral("name"),
        QString::fromLatin1(Edge::kDefaultSocketName));
    QCommandLineOption intervalOpt(
        {QStringLiteral("i"), QStringLiteral("interval")},
        QStringLiteral("Telemetry sample interval in ms"),
        QStringLiteral("ms"),
        QStringLiteral("500"));
    parser.addOption(socketOpt);
    parser.addOption(intervalOpt);
    parser.process(app);

    const QString socketName = parser.value(socketOpt);
    const int intervalMs = parser.value(intervalOpt).toInt();

    Edge::DaemonServer server(socketName, intervalMs);
    QTextStream out(stdout);
    QTextStream err(stderr);
    if (!server.start()) {
        err << "Failed to start edge_daemon on socket: " << socketName << Qt::endl;
        return 1;
    }

    out << "edge_daemon running on local IPC: " << socketName
        << " (interval=" << intervalMs << "ms)" << Qt::endl;
    return app.exec();
}
