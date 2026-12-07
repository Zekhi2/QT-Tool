import QtQuick

Rectangle {
    id: tip

    property string text: ""
    property bool targetHovered: false
    property bool _armed: false

    readonly property bool shown: TqUiProfile.hasHover && text.length > 0 && _armed

    onTargetHoveredChanged: {
        if (!TqUiProfile.hasHover) {
            _armed = false
            return
        }
        if (targetHovered) {
            delayTimer.restart()
        } else {
            delayTimer.stop()
            _armed = false
        }
    }

    Timer {
        id: delayTimer
        interval: 380
        onTriggered: tip._armed = true
    }

    z: 960
    visible: opacity > 0.01
    opacity: shown ? 1.0 : 0.0
    implicitWidth: lbl.implicitWidth + 18
    implicitHeight: lbl.implicitHeight + 10
    radius: TqTheme.radiusSm
    color: TqTheme.surface
    border.width: 1
    border.color: TqTheme.outline

    Behavior on opacity {
        NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic }
    }

    TqElevation {
        level: "sm"
    }

    Text {
        id: lbl
        anchors.centerIn: parent
        text: tip.text
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(12)
        color: TqTheme.textPrimary
    }
}
