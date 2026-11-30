import QtQuick
import QtQuick.Window

Item {
    id: frame

    required property Window targetWindow
    readonly property int edge: 6
    readonly property int corner: 10
    readonly property bool activeFrame: targetWindow && targetWindow.visibility !== Window.Maximized && targetWindow.visibility !== Window.FullScreen

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: TqTheme.outline
        border.width: frame.activeFrame ? 1 : 0
    }

    Item {
        anchors.fill: parent
        visible: frame.activeFrame

        MouseArea {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: frame.corner; anchors.rightMargin: frame.corner
            height: frame.edge
            cursorShape: Qt.SizeVerCursor
            onPressed: frame.targetWindow.startSystemResize(Qt.TopEdge)
        }
        MouseArea {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.leftMargin: frame.corner; anchors.rightMargin: frame.corner
            height: frame.edge
            cursorShape: Qt.SizeVerCursor
            onPressed: frame.targetWindow.startSystemResize(Qt.BottomEdge)
        }
        MouseArea {
            anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left
            anchors.topMargin: frame.corner; anchors.bottomMargin: frame.corner
            width: frame.edge
            cursorShape: Qt.SizeHorCursor
            onPressed: frame.targetWindow.startSystemResize(Qt.LeftEdge)
        }
        MouseArea {
            anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.right: parent.right
            anchors.topMargin: frame.corner; anchors.bottomMargin: frame.corner
            width: frame.edge
            cursorShape: Qt.SizeHorCursor
            onPressed: frame.targetWindow.startSystemResize(Qt.RightEdge)
        }
        MouseArea {
            anchors.left: parent.left; anchors.top: parent.top
            width: frame.corner; height: frame.corner
            cursorShape: Qt.SizeFDiagCursor
            onPressed: frame.targetWindow.startSystemResize(Qt.LeftEdge | Qt.TopEdge)
        }
        MouseArea {
            anchors.right: parent.right; anchors.top: parent.top
            width: frame.corner; height: frame.corner
            cursorShape: Qt.SizeBDiagCursor
            onPressed: frame.targetWindow.startSystemResize(Qt.RightEdge | Qt.TopEdge)
        }
        MouseArea {
            anchors.left: parent.left; anchors.bottom: parent.bottom
            width: frame.corner; height: frame.corner
            cursorShape: Qt.SizeBDiagCursor
            onPressed: frame.targetWindow.startSystemResize(Qt.LeftEdge | Qt.BottomEdge)
        }
        MouseArea {
            anchors.right: parent.right; anchors.bottom: parent.bottom
            width: frame.corner; height: frame.corner
            cursorShape: Qt.SizeFDiagCursor
            onPressed: frame.targetWindow.startSystemResize(Qt.RightEdge | Qt.BottomEdge)
        }
    }
}
