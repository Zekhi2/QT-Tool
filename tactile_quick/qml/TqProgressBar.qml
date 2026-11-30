import QtQuick

Rectangle {
    id: root

    property real value: 0.0 // 0.0 .. 1.0
    property bool indeterminate: false
    property color activeColor: TqTheme.accent
    property color trackColor: TqTheme.surfaceAlt

    readonly property real clampedValue: Math.max(0.0, Math.min(1.0, value))

    implicitWidth: 180
    implicitHeight: 6
    radius: height * 0.5
    color: trackColor
    clip: true

    Rectangle {
        id: bar
        property real slidePos: 0.0

        height: parent.height
        radius: parent.radius
        color: root.activeColor
        width: root.indeterminate ? Math.max(28, parent.width * 0.32) : parent.width * root.clampedValue
        x: root.indeterminate ? (slidePos * (parent.width - width)) : 0

        Behavior on width {
            enabled: !root.indeterminate
            NumberAnimation { duration: TqMotion.gentle; easing.type: Easing.OutCubic }
        }

        SequentialAnimation on slidePos {
            running: root.indeterminate && root.visible && !TqMotion.reduceAnimations
            loops: Animation.Infinite
            NumberAnimation { from: 0.0; to: 1.0; duration: 750; easing.type: Easing.InOutCubic }
            NumberAnimation { from: 1.0; to: 0.0; duration: 750; easing.type: Easing.InOutCubic }
        }
    }
}
