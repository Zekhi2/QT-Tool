import QtQuick
import QtQuick.Window
import TactileQuick

Item {
    id: shell
    property Window targetWindow: null

    AppWorkspace {
        anchors.fill: parent
    }
}
