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

bool instantiateProbe(QQmlEngine &engine, const char *uri, const QByteArray &qmlSrc, std::unique_ptr<QObject> &outObj) {
    QQmlComponent comp(&engine);
    comp.setData(qmlSrc, QUrl(QString::fromUtf8(uri)));
    if (comp.status() != QQmlComponent::Ready || !comp.errors().isEmpty()) {
        QString errs;
        for (const QQmlError &e : comp.errors()) {
            errs += e.toString() + QStringLiteral("; ");
        }
        expect(false, QStringLiteral("%1 failed to compile: %2").arg(QString::fromUtf8(uri), errs));
        return false;
    }
    outObj.reset(comp.create());
    expect(outObj != nullptr, QStringLiteral("%1 failed to instantiate").arg(QString::fromUtf8(uri)));
    return outObj != nullptr;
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

    // 0. Ensure 9-patch shadow assets are embedded in QRC
    expect(QFile::exists(QStringLiteral(":/qt/qml/TactileQuick/assets/shadow_md.png")),
           QStringLiteral("Missing shadow_md.png in TactileQuick QRC"));
    expect(QFile::exists(QStringLiteral(":/qt/qml/TactileQuick/assets/shadow_lg.png")),
           QStringLiteral("Missing shadow_lg.png in TactileQuick QRC"));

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

    // 1. Ensure every *.qml file in qml/ is registered into CMake QML resources and instantiates cleanly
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

        std::unique_ptr<QObject> instance;
        instantiateProbe(engine, QStringLiteral("qrc:/test/%1.qml").arg(typeName).toUtf8().constData(), qmlSrc, instance);
    }

    // 2. Verify Singletons & TqTheme.sp() / accentPreset / TqMotion
    {
        std::unique_ptr<QObject> probeObj;
        const QByteArray singletonProbe =
            "import QtQuick\n"
            "import TactileQuick\n"
            "Item {\n"
            "    property int scaled: TqTheme.sp(14)\n"
            "    property color accentC: TqTheme.accent\n"
            "    property int fastMs: TqMotion.fast\n"
            "    property bool touch: TqUiProfile.touchOnly\n"
            "    property bool darkSelectionOk: false\n"
            "    property bool lightSelectionOk: false\n"
            "    Component.onCompleted: {\n"
            "        TqTheme.darkMode = true\n"
            "        darkSelectionOk = (TqTheme.selectionBg !== TqTheme.surface) && (TqTheme.selectionText !== TqTheme.selectionBg)\n"
            "        TqTheme.darkMode = false\n"
            "        lightSelectionOk = (TqTheme.selectionBg !== TqTheme.surface) && (TqTheme.selectionText !== TqTheme.selectionBg)\n"
            "        TqTheme.darkMode = true\n"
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
        if (instantiateProbe(engine, "qrc:/test/SingletonProbe.qml", singletonProbe, probeObj)) {
            expect(probeObj->property("scaled").toInt() == 16,
                   QStringLiteral("TqTheme.sp(14) at 1.15x should round to 16"));
            expect(probeObj->property("fastMs").toInt() == 0,
                   QStringLiteral("TqMotion.fast should be 0 when reduceAnimations=true"));
            expect(probeObj->property("darkSelectionOk").toBool(),
                   QStringLiteral("TqTheme dark selection tokens must contrast with surface and each other"));
            expect(probeObj->property("lightSelectionOk").toBool(),
                   QStringLiteral("TqTheme light selection tokens must contrast with surface and each other"));
        }
    }

    // 3. Verify TqAnimatedNumber grouped font syntax & rolling text update
    {
        std::unique_ptr<QObject> numObj;
        const QByteArray numProbe =
            "import QtQuick\n"
            "import TactileQuick\n"
            "Item {\n"
            "    property string rendered: num.text\n"
            "    TqAnimatedNumber {\n"
            "        id: num\n"
            "        value: 12.3\n"
            "        decimals: 1\n"
            "        suffix: '%'\n"
            "        font.pixelSize: 24\n"
            "    }\n"
            "    Component.onCompleted: {\n"
            "        num.value = 45.6\n"
            "        rendered = num.text\n"
            "    }\n"
            "}\n";
        if (instantiateProbe(engine, "qrc:/test/AnimatedNumberProbe.qml", numProbe, numObj)) {
            expect(numObj->property("rendered").toString() == QStringLiteral("45.6%"),
                   QStringLiteral("TqAnimatedNumber should format updated value as 45.6%"));
        }
    }

    // 4. Verify TqOverlayManager Esc priority stack
    {
        std::unique_ptr<QObject> ovObj;
        const QByteArray ovProbe =
            "import QtQuick\n"
            "import TactileQuick\n"
            "Item {\n"
            "    property string log: ''\n"
            "    property bool firstEsc: false\n"
            "    property bool secondEsc: false\n"
            "    property int remainingCount: -1\n"
            "    Component.onCompleted: {\n"
            "        TqOverlayManager.registerOverlay('modal_1', this, function() { log += 'M'; TqOverlayManager.unregisterOverlay('modal_1') }, 500, null)\n"
            "        TqOverlayManager.registerOverlay('menu_1', this, function() { log += 'P'; TqOverlayManager.unregisterOverlay('menu_1') }, 700, null)\n"
            "        firstEsc = TqOverlayManager.handleEscape()\n"
            "        secondEsc = TqOverlayManager.handleEscape()\n"
            "        remainingCount = TqOverlayManager.activeCount\n"
            "    }\n"
            "}\n";
        if (instantiateProbe(engine, "qrc:/test/OverlayProbe.qml", ovProbe, ovObj)) {
            expect(ovObj->property("firstEsc").toBool() && ovObj->property("secondEsc").toBool(),
                   QStringLiteral("TqOverlayManager.handleEscape should consume both overlays"));
            expect(ovObj->property("log").toString() == QStringLiteral("PM"),
                   QStringLiteral("TqOverlayManager should close higher-priority PopupMenu before Modal"));
            expect(ovObj->property("remainingCount").toInt() == 0,
                   QStringLiteral("TqOverlayManager activeCount should return to 0"));
        }
    }

    // 5. Verify TqMaskedInput IPv4 / MAC validation
    {
        std::unique_ptr<QObject> maskObj;
        const QByteArray maskProbe =
            "import QtQuick\n"
            "import TactileQuick\n"
            "Item {\n"
            "    property bool ipOk: false\n"
            "    property bool ipBad: true\n"
            "    property bool macOk: false\n"
            "    TqMaskedInput { id: ip; preset: 'ipv4'; text: '192.168.10.50' }\n"
            "    TqMaskedInput { id: mac; preset: 'mac'; text: 'AA:BB:CC:DD:EE:FF' }\n"
            "    Component.onCompleted: {\n"
            "        ipOk = ip.valid\n"
            "        ip.text = '192.168.999.1'\n"
            "        ipBad = ip.valid\n"
            "        macOk = mac.valid\n"
            "    }\n"
            "}\n";
        if (instantiateProbe(engine, "qrc:/test/MaskedInputProbe.qml", maskProbe, maskObj)) {
            expect(maskObj->property("ipOk").toBool(), QStringLiteral("TqMaskedInput should accept valid IPv4"));
            expect(!maskObj->property("ipBad").toBool(), QStringLiteral("TqMaskedInput should reject 192.168.999.1"));
            expect(maskObj->property("macOk").toBool(), QStringLiteral("TqMaskedInput should accept valid MAC"));
        }
    }

    // 6. Verify TqComboBox multi-select & TqTable ListModel + multiSelect
    {
        std::unique_ptr<QObject> comboTableObj;
        const QByteArray ctProbe =
            "import QtQuick\n"
            "import TactileQuick\n"
            "Item {\n"
            "    property int chipCount: 0\n"
            "    property int selectedCount: 0\n"
            "    TqComboBox {\n"
            "        id: combo\n"
            "        multiSelect: true\n"
            "        items: [{ label: 'CAN0', value: 'can0' }, { label: 'UART1', value: 'uart1' }]\n"
            "    }\n"
            "    ListModel {\n"
            "        id: lm\n"
            "        ListElement { node: 'can0'; state: 'UP' }\n"
            "        ListElement { node: 'uart1'; state: 'IDLE' }\n"
            "    }\n"
            "    TqTable {\n"
            "        id: tbl\n"
            "        width: 400\n"
            "        height: 180\n"
            "        multiSelect: true\n"
            "        columns: [{ key: 'node', title: 'Node' }, { key: 'state', title: 'State' }]\n"
            "        model: lm\n"
            "    }\n"
            "    Component.onCompleted: {\n"
            "        combo.toggleValue('can0')\n"
            "        combo.toggleValue('uart1')\n"
            "        chipCount = combo.selectedValues.length\n"
            "        tbl.toggleMultiRow(0)\n"
            "        tbl.toggleMultiRow(1)\n"
            "        selectedCount = tbl.selectedRows.length\n"
            "    }\n"
            "}\n";
        if (instantiateProbe(engine, "qrc:/test/ComboTableProbe.qml", ctProbe, comboTableObj)) {
            expect(comboTableObj->property("chipCount").toInt() == 2,
                   QStringLiteral("TqComboBox multiSelect should hold 2 values"));
            expect(comboTableObj->property("selectedCount").toInt() == 2,
                   QStringLiteral("TqTable multiSelect with ListModel should hold 2 selected rows"));
        }
    }

    // 7. Verify TqPageTransition shows page 0 immediately on initial load
    {
        std::unique_ptr<QObject> ptObj;
        const QByteArray ptProbe =
            "import QtQuick\n"
            "import TactileQuick\n"
            "Item {\n"
            "    property bool p0Vis: false\n"
            "    property bool p1Vis: true\n"
            "    TqPageTransition {\n"
            "        width: 400; height: 300\n"
            "        Item { id: p0 }\n"
            "        Item { id: p1 }\n"
            "    }\n"
            "    Component.onCompleted: {\n"
            "        p0Vis = p0.visible\n"
            "        p1Vis = p1.visible\n"
            "    }\n"
            "}\n";
        if (instantiateProbe(engine, "qrc:/test/PageTransitionProbe.qml", ptProbe, ptObj)) {
            expect(ptObj->property("p0Vis").toBool(),
                   QStringLiteral("TqPageTransition page 0 must be visible initially"));
            expect(!ptObj->property("p1Vis").toBool(),
                   QStringLiteral("TqPageTransition page 1 must be hidden initially"));
        }
    }

    // 8. Verify TqPillTabs semantic tones & TqFolderTabs ERROR tab instantiation
    {
        std::unique_ptr<QObject> tabObj;
        const QByteArray tabProbe =
            "import QtQuick\n"
            "import TactileQuick\n"
            "Item {\n"
            "    property bool pillWidthOk: false\n"
            "    property bool folderWidthOk: false\n"
            "    TqPillTabs {\n"
            "        id: pill\n"
            "        items: [{ label: 'ALL', tone: 'accent' }, { label: 'WARN', tone: 'warn' }, { label: 'ERROR', tone: 'danger' }]\n"
            "        currentIndex: 2\n"
            "    }\n"
            "    TqFolderTabs {\n"
            "        id: folder\n"
            "        items: ['ALL', 'INFO', 'WARN', 'ERROR']\n"
            "        currentIndex: 3\n"
            "    }\n"
            "    Component.onCompleted: {\n"
            "        pillWidthOk = pill.implicitWidth >= 180\n"
            "        folderWidthOk = folder.implicitWidth >= 220\n"
            "    }\n"
            "}\n";
        if (instantiateProbe(engine, "qrc:/test/TabsProbe.qml", tabProbe, tabObj)) {
            expect(tabObj->property("pillWidthOk").toBool(),
                   QStringLiteral("TqPillTabs should size cleanly for tone items"));
            expect(tabObj->property("folderWidthOk").toBool(),
                   QStringLiteral("TqFolderTabs should size cleanly for ERROR tab"));
        }
    }

    if (g_failures > 0) {
        std::cerr << g_failures << " TactileQuick QML test(s) failed." << std::endl;
        return 1;
    }
    std::cout << "All " << files.size() << " TactileQuick QML modules & functional probes passed." << std::endl;
    return 0;
}
