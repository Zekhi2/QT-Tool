#include <QFont>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>

int main(int argc, char *argv[]) {
    qputenv("QT_QUICK_CONTROLS_MATERIAL_VARIANT", "Normal");

    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("SrtRenamerQml"));
    app.setOrganizationName(QStringLiteral("LocalTools"));

    QFont appFont;
    appFont.setFamilies({
        QStringLiteral("Roboto"),
        QStringLiteral("Noto Sans SC"),
        QStringLiteral("Microsoft YaHei UI"),
    });
    appFont.setPointSize(10);
    appFont.setStyleStrategy(QFont::PreferAntialias);
    app.setFont(appFont);

    QQuickStyle::setStyle(QStringLiteral("Material"));

    QQmlApplicationEngine engine;
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection
    );
    engine.loadFromModule(QStringLiteral("SrtRenamerQml"), QStringLiteral("Main"));

    return app.exec();
}
