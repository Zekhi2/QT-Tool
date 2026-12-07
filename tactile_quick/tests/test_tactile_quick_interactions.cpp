#include <QObject>
#include <QQmlEngine>
#include <QQmlExtensionPlugin>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QSGRendererInterface>
#include <QtQuickTest/quicktest.h>

Q_IMPORT_QML_PLUGIN(TactileQuickPlugin)

class TqQuickTestSetup : public QObject {
    Q_OBJECT

public slots:
    void applicationAvailable() {
        QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
        QQuickStyle::setStyle(QStringLiteral("Basic"));
    }

    void qmlEngineAvailable(QQmlEngine *engine) {
        engine->addImportPath(QStringLiteral(":/qt/qml"));
    }
};

QUICK_TEST_MAIN_WITH_SETUP(TactileQuickInteractions, TqQuickTestSetup)

#include "test_tactile_quick_interactions.moc"
