import QtQuick

Item {
    id: root

    property int inset: 0
    implicitHeight: 1
    implicitWidth: 100

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: root.inset
        anchors.rightMargin: root.inset
        color: TqTheme.divider
    }
}
