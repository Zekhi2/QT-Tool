import QtQuick

Rectangle {
    id: ring

    property Item target: parent
    property int ringRadius: TqTheme.radiusMd + 3

    z: 20
    anchors.fill: parent
    anchors.margins: -3
    radius: ringRadius
    color: "transparent"
    border.width: 2
    border.color: TqTheme.accent
    visible: opacity > 0.01
    opacity: (target && target.activeFocus && TqOverlayManager.keyboardNavActive) ? 1.0 : 0.0

    Behavior on opacity {
        NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic }
    }
}
