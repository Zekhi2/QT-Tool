#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQmlError>
#include <QQmlExtensionPlugin>
#include <QQuickStyle>
#include <QSet>
#include <iostream>
#include <memory>

Q_IMPORT_QML_PLUGIN(TactileQuickPlugin)

namespace {

int g_failures = 0;

void expect(bool cond, const QString &msg) {
    if (!cond) {
        ++g_failures;
        std::cerr << "[FAIL] " << msg.toStdString() << std::endl;
    }
}

} // namespace

int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QQmlEngine engine;
    const QString qmlSourceDir = QString::fromUtf8(TACTILE_QUICK_QML_DIR);
    QDir dir(qmlSourceDir);
    const QStringList files = dir.entryList({QStringLiteral("*.qml")}, QDir::Files, QDir::Name);
    expect(!files.isEmpty(), QStringLiteral("TACTILE_QUICK_QML_DIR must contain QML files"));

    const QSet<QString> singletons = {
        QStringLiteral("TqTheme.qml"),
        QStringLiteral("TqMotion.qml"),
        QStringLiteral("TqUiProfile.qml"),
        QStringLiteral("TqOverlayManager.qml"),
    };
    const QSet<QString> needsWindow = {
        QStringLiteral("TqDesktopChrome.qml"),
        QStringLiteral("TqWindowFrame.qml"),
    };

    // 1. Ensure every *.qml file in qml/ is registered into CMake QML resources (prevents missing-type black screens)
    for (const QString &fileName : files) {
        const QString qrcPath = QStringLiteral(":/qt/qml/TactileQuick/%1").arg(fileName);
        expect(QFile::exists(qrcPath), QStringLiteral("Missing from TactileQuick CMake TQ_QML_FILES: %1").arg(fileName));

        if (singletons.contains(fileName)) {
            continue;
        }

        const QString typeName = fileName.chopped(4); // strip ".qml"
        QByteArray qmlSrc;
        if (needsWindow.contains(fileName)) {
            qmlSrc = QStringLiteral(
                "import QtQuick\n"
                "import QtQuick.Window\n"
                "import TactileQuick\n"
                "Window { id: w; visible: false; %1 { targetWindow: w } }\n")
                .arg(typeName)
                .toUtf8();
        } else {
            qmlSrc = QStringLiteral(
                "import QtQuick\n"
                "import TactileQuick\n"
                "%1 {}\n")
                .arg(typeName)
                .toUtf8();
        }

        QQmlComponent comp(&engine);
        comp.setData(qmlSrc, QUrl(QStringLiteral("qrc:/test/%1.qml").arg(typeName)));
        if (comp.status() != QQmlComponent::Ready || !comp.errors().isEmpty()) {
            QString errs;
            for (const QQmlError &e : comp.errors()) {
                errs += e.toString() + QStringLiteral("; ");
            }
            expect(false, QStringLiteral("Component %1 failed to compile: %2").arg(typeName, errs));
            continue;
        }
        std::unique_ptr<QObject> instance(comp.create());
        expect(instance != nullptr, QStringLiteral("Component %1 failed to instantiate").arg(typeName));
    }

    // 2. Verify Singletons & TqTheme.sp() / accentPreset / TqMotion
    const QByteArray singletonProbe =
        "import QtQuick\n"
        "import TactileQuick\n"
        "Item {\n"
        "    property int scaled: TqTheme.sp(14)\n"
        "    property color accentC: TqTheme.accent\n"
        "    property int fastMs: TqMotion.fast\n"
        "    property bool touch: TqUiProfile.touchOnly\n"
        "    Component.onCompleted: {\n"
        "        TqTheme.uiScale = 1.15\n"
        "        TqTheme.accentPreset = 'teal'\n"
        "        TqMotion.reduceAnimations = true\n"
        "        scaled = TqTheme.sp(14)\n"
        "        fastMs = TqMotion.fast\n"
        "        TqTheme.uiScale = 1.0\n"
        "        TqTheme.accentPreset = 'default'\n"
        "        TqMotion.reduceAnimations = false\n"
        "    }\n"
        "}\n";
    QQmlComponent probeComp(&engine);
    probeComp.setData(singletonProbe, QUrl(QStringLiteral("qrc:/test/SingletonProbe.qml")));
    expect(probeComp.status() == QQmlComponent::Ready && probeComp.errors().isEmpty(),
           QStringLiteral("SingletonProbe failed to compile"));
    std::unique_ptr<QObject> probeObj(probeComp.create());
    expect(probeObj != nullptr, QStringLiteral("SingletonProbe failed to instantiate"));
    if (probeObj) {
        expect(probeObj->property("scaled").toInt() == 16, QStringLiteral("TqTheme.sp(14) at 1.15x should round to 16"));
        expect(probeObj->property("fastMs").toInt() == 0, QStringLiteral("TqMotion.fast should be 0 when reduceAnimations=true"));
    }

    if (g_failures > 0) {
        std::cerr << g_failures << " TactileQuick QML test(s) failed." << std::endl;
        return 1;
    }
    std::cout << "All " << files.size() << " TactileQuick QML modules & singletons passed." << std::endl;
    return 0;
}
