#include <cstdio>

#include <QCommandLineOption>
#include <QCommandLineParser>
#include <QCoreApplication>
#include <QFile>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlError>
#include <QQmlExtensionPlugin>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSGRendererInterface>
#include <QVariantMap>

Q_IMPORT_QML_PLUGIN(TactileQuickPlugin)

namespace {

QString pickInstalledFont(const QStringList &installed, const QStringList &candidates, const QString &fallback) {
    for (const QString &name : candidates) {
        if (installed.contains(name, Qt::CaseInsensitive)) {
            return name;
        }
    }
    return fallback;
}

bool parseSizeArg(const QString &text, int *wOut, int *hOut) {
    const QStringList parts = text.toLower().split(QLatin1Char('x'));
    if (parts.size() != 2) return false;
    bool okW = false;
    bool okH = false;
    const int w = parts[0].toInt(&okW);
    const int h = parts[1].toInt(&okH);
    if (!okW || !okH || w < 640 || h < 400) return false;
    *wOut = w;
    *hOut = h;
    return true;
}

} // namespace

int main(int argc, char *argv[]) {
    bool forceSoftware = qEnvironmentVariable("QT_QUICK_BACKEND").compare(QStringLiteral("software"), Qt::CaseInsensitive) == 0;
    for (int i = 1; i < argc; ++i) {
        if (QString::fromLocal8Bit(argv[i]) == QStringLiteral("--software")) {
            forceSoftware = true;
            break;
        }
    }
    if (forceSoftware) {
        QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
    }
    QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering);

    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("TactileQuickGallery"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));
    app.setOrganizationName(QStringLiteral("LocalTools"));

    QCommandLineParser parser;
    parser.addHelpOption();
    parser.addVersionOption();

    QCommandLineOption embeddedOpt(QStringLiteral("embedded"), QStringLiteral("Run in embedded touch profile"));
    QCommandLineOption softwareOpt(QStringLiteral("software"), QStringLiteral("Force software renderer"));
    QCommandLineOption sizeOpt(QStringLiteral("size"), QStringLiteral("Initial window size WxH"), QStringLiteral("WxH"));
    QCommandLineOption fontFileOpt(QStringLiteral("font-file"), QStringLiteral("Runtime CJK font file (.ttf/.otf/.ttc)"), QStringLiteral("path"));
    parser.addOption(embeddedOpt);
    parser.addOption(softwareOpt);
    parser.addOption(sizeOpt);
    parser.addOption(fontFileOpt);
    parser.process(app);

    const bool embeddedMode = parser.isSet(embeddedOpt);
    int initialWidth = embeddedMode ? 1024 : 1120;
    int initialHeight = embeddedMode ? 600 : 720;
    if (parser.isSet(sizeOpt)) {
        parseSizeArg(parser.value(sizeOpt), &initialWidth, &initialHeight);
    }

    QStringList customFontFamilies;
    QString customFontPath = parser.value(fontFileOpt).trimmed();
    if (customFontPath.isEmpty()) {
        customFontPath = qEnvironmentVariable("TQ_FONT_FILE").trimmed();
    }
    if (!customFontPath.isEmpty() && QFile::exists(customFontPath)) {
        const int fontId = QFontDatabase::addApplicationFont(customFontPath);
        if (fontId >= 0) {
            customFontFamilies = QFontDatabase::applicationFontFamilies(fontId);
        }
    }

    const QStringList installedFonts = QFontDatabase::families();
#if defined(Q_OS_WIN)
    const QString uiFont = !customFontFamilies.isEmpty()
        ? customFontFamilies.first()
        : pickInstalledFont(
            installedFonts,
            {
                QStringLiteral("Microsoft YaHei UI"),
                QStringLiteral("Microsoft YaHei"),
                QStringLiteral("Segoe UI"),
            },
            QStringLiteral("Microsoft YaHei UI"));
    QStringList cjkFallback = customFontFamilies;
    cjkFallback << QStringLiteral("Microsoft YaHei UI") << QStringLiteral("Microsoft YaHei");
    QFont::insertSubstitutions(QStringLiteral("Roboto"), cjkFallback);
    QFont::insertSubstitutions(QStringLiteral("Segoe UI"), cjkFallback);
    const QString monoDefault = QStringLiteral("Consolas");
#else
    const QString uiFont = !customFontFamilies.isEmpty()
        ? customFontFamilies.first()
        : pickInstalledFont(
            installedFonts,
            {
                QStringLiteral("Noto Sans CJK SC"),
                QStringLiteral("Noto Sans SC"),
                QStringLiteral("Source Han Sans SC"),
                QStringLiteral("WenQuanYi Micro Hei"),
                QStringLiteral("DejaVu Sans"),
            },
            QStringLiteral("Noto Sans CJK SC"));
    QStringList cjkFallback = customFontFamilies;
    cjkFallback << QStringLiteral("Noto Sans CJK SC")
                << QStringLiteral("Noto Sans SC")
                << QStringLiteral("Source Han Sans SC")
                << QStringLiteral("WenQuanYi Micro Hei")
                << QStringLiteral("DejaVu Sans");
    QFont::insertSubstitutions(QStringLiteral("Roboto"), cjkFallback);
    const QString monoDefault = QStringLiteral("monospace");
#endif

    const QString monoFont = pickInstalledFont(
        installedFonts,
        {
            QStringLiteral("JetBrains Mono"),
            QStringLiteral("Cascadia Mono"),
            QStringLiteral("Consolas"),
            QStringLiteral("DejaVu Sans Mono"),
            QStringLiteral("Liberation Mono"),
        },
        monoDefault);

    QFont::insertSubstitutions(uiFont, cjkFallback);
    QFont::insertSubstitutions(monoFont, cjkFallback);

    QFont appFont(uiFont);
    appFont.setFamilies(QStringList{uiFont} + cjkFallback);
    appFont.setPointSize(10);
    appFont.setHintingPreference(QFont::PreferDefaultHinting);
    appFont.setStyleStrategy(QFont::PreferAntialias);
    app.setFont(appFont);

    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QQmlApplicationEngine engine;
    const QVariantMap launchConfig{
        {QStringLiteral("embedded"), embeddedMode},
        {QStringLiteral("softwareRenderer"), forceSoftware},
        {QStringLiteral("initialWidth"), initialWidth},
        {QStringLiteral("initialHeight"), initialHeight},
        {QStringLiteral("uiFontFamily"), uiFont},
        {QStringLiteral("monoFontFamily"), monoFont},
    };
    engine.rootContext()->setContextProperty(QStringLiteral("galleryConfig"), launchConfig);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::warnings,
        &app,
        [](const QList<QQmlError> &warnings) {
            for (const QQmlError &w : warnings) {
                std::fprintf(stderr, "%s\n", qPrintable(w.toString()));
            }
            std::fflush(stderr);
        });

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);

    engine.loadFromModule(QStringLiteral("TactileQuickGalleryApp"), QStringLiteral("Main"));
    if (engine.rootObjects().isEmpty()) {
        return -1;
    }

    return app.exec();
}
