import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import TactileQuick

Item {
    id: shell
    property Window targetWindow: null

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        TqDesktopChrome {
            Layout.fillWidth: true
            targetWindow: shell.targetWindow
            title: "EdgeConsole"
            modeTag: TqUiProfile.softwareRenderer ? "SW" : "DESKTOP"
        }

        AppWorkspace {
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }

    TqWindowFrame {
        anchors.fill: parent
        targetWindow: shell.targetWindow
    }
}
