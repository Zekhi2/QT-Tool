#include <QFont>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>

int main(int argc, char *argv[]) {
    qputenv("QT_QUICK_CONTROLS_MATERIAL_VARIANT", "Normal");

    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("SrtRenamerQml"));
    app.setOrganizationName(QStringLiteral("LocalTools"));

    // Material 主题内部默认请求 "Roboto"（纯西文字体），
    // 为其注册中文回退，避免 Windows DirectWrite 回落到宋体 (SimSun)。
    QFont::insertSubstitutions(QStringLiteral("Roboto"), {
        QStringLiteral("Noto Sans SC"),
        QStringLiteral("Microsoft YaHei UI"),
    });

    QFont appFont(QStringLiteral("Noto Sans SC"));
    appFont.setFamilies({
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
    engine.loadFromModule(QStringLiteral("SrtRenamerQmlApp"), QStringLiteral("Main"));

    return app.exec();
}
