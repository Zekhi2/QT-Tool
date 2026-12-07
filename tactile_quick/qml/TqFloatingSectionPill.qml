import QtQuick

Item {
    id: pillRoot

    property Flickable targetView: null
    property string text: ""
    property int hideDelayMs: 1100
    property bool alwaysVisible: false
    property bool _shown: false

    readonly property bool activeShown: text.length > 0 && (alwaysVisible || _shown)

    function poke() {
        if (text.length === 0) return
        _shown = true
        hideTimer.restart()
    }

    z: 15
    anchors.top: parent ? parent.top : undefined
    anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined
    anchors.topMargin: activeShown ? 10 : 2
    implicitWidth: pillBox.implicitWidth
    implicitHeight: pillBox.implicitHeight
    visible: opacity > 0.01
    opacity: activeShown ? 1.0 : 0.0

    Behavior on opacity {
        NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
    }
    Behavior on anchors.topMargin {
        NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
    }

    Timer {
        id: hideTimer
        interval: Math.max(250, pillRoot.hideDelayMs)
        onTriggered: {
            if (pillRoot.targetView && (pillRoot.targetView.moving || pillRoot.targetView.dragging || pillRoot.targetView.flicking)) {
                restart()
                return
            }
            pillRoot._shown = false
        }
    }

    Connections {
        target: pillRoot.targetView
        enabled: pillRoot.targetView !== null
        function onMovingChanged() {
            if (pillRoot.targetView.moving) pillRoot.poke()
        }
        function onDraggingChanged() {
            if (pillRoot.targetView.dragging) pillRoot.poke()
        }
        function onFlickingChanged() {
            if (pillRoot.targetView.flicking) pillRoot.poke()
        }
        function onContentYChanged() {
            if (pillRoot.targetView.contentHeight > pillRoot.targetView.height + 4) {
                pillRoot.poke()
            }
        }
    }

    Rectangle {
        id: pillBox
        implicitWidth: Math.max(64, pillLabel.implicitWidth + 24)
        implicitHeight: 28
        radius: TqTheme.radiusPill
        color: TqTheme.surface
        border.width: 1
        border.color: TqTheme.outline

        TqElevation {
            level: pillRoot.activeShown ? "sm" : "none"
        }

        Text {
            id: pillLabel
            anchors.centerIn: parent
            text: pillRoot.text
            font.family: TqTheme.fontFamily
            font.pixelSize: TqTheme.sp(12)
            font.weight: Font.DemiBold
            color: TqTheme.textPrimary
        }
    }
}
