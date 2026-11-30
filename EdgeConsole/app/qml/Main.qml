import QtQuick
import QtQuick.Window
import TactileQuick

Window {
    id: root

    width: appLaunchConfig.initialWidth
    height: appLaunchConfig.initialHeight
    minimumWidth: appLaunchConfig.embedded ? 800 : 880
    minimumHeight: appLaunchConfig.embedded ? 480 : 560
    visible: true
    title: "EdgeConsole"
    color: TqTheme.canvas

    flags: appLaunchConfig.embedded
           ? (Qt.Window | Qt.FramelessWindowHint)
           : (Qt.Window | Qt.FramelessWindowHint | Qt.WindowSystemMenuHint | Qt.WindowMinimizeButtonHint | Qt.WindowMaximizeButtonHint)

    Component.onCompleted: {
        TqUiProfile.embedded = !!appLaunchConfig.embedded
        TqUiProfile.softwareRenderer = !!appLaunchConfig.softwareRenderer
        if (appLaunchConfig.uiFontFamily) {
            TqTheme.fontFamily = appLaunchConfig.uiFontFamily
        }
        if (appLaunchConfig.monoFontFamily) {
            TqTheme.monoFontFamily = appLaunchConfig.monoFontFamily
        }
    }

    Loader {
        id: shellLoader
        anchors.fill: parent
        source: appLaunchConfig.embedded ? "EmbeddedShell.qml" : "DesktopShell.qml"
        onLoaded: {
            if (item && item.hasOwnProperty("targetWindow")) {
                item.targetWindow = root
            }
        }
        onStatusChanged: {
            if (status === Loader.Error) {
                console.error("Failed to load shell:", source)
                Qt.exit(2)
            }
        }
    }
}
