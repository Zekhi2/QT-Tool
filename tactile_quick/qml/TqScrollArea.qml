import QtQuick
import QtQuick.Controls

Item {
    id: root

    property int padding: 14
    property bool elastic: TqUiProfile.embedded
    default property alias contentData: innerCol.data

    readonly property bool hasTopOverflow: flick.contentY > 2
    readonly property bool hasBottomOverflow: (flick.contentHeight - flick.height - flick.contentY) > 2

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: innerCol.implicitHeight + root.padding * 2
        boundsBehavior: root.elastic ? Flickable.DragOverBounds : Flickable.StopAtBounds
        flickDeceleration: root.elastic ? 1800 : 2500
        maximumFlickVelocity: root.elastic ? 2400 : 3000
        ScrollBar.vertical: TqScrollBar {}

        Column {
            id: innerCol
            x: root.padding
            y: root.padding
            width: Math.max(0, flick.width - root.padding * 2)
            spacing: 12
        }
    }

    // Telegram ScrollArea top/bottom hairline shadows
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 2
        color: TqTheme.divider
        opacity: root.hasTopOverflow ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: TqMotion.fast } }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 2
        color: TqTheme.divider
        opacity: root.hasBottomOverflow ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: TqMotion.fast } }
    }
}
