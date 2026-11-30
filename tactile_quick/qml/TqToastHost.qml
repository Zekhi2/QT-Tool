import QtQuick
import QtQuick.Layouts

Item {
    id: host

    z: 950
    implicitHeight: toastCol.implicitHeight

    signal actionTriggered(string actionId)

    ListModel {
        id: toastModel
    }

    function show(message, tone, durationMs, actionLabel, actionId) {
        var ttl = durationMs || 2600
        var id = Date.now() + Math.floor(Math.random() * 10000)
        toastModel.append({
            toastId: id,
            message: message,
            tone: tone || "neutral",
            actionLabel: actionLabel || "",
            actionId: actionId || "",
            closing: false,
            expireAt: Date.now() + ttl,
            removeAt: Date.now() + ttl + TqMotion.toastExit + 40
        })
        while (toastModel.count > 4) {
            toastModel.remove(0)
        }
        cleanupTimer.start()
    }

    function dismissById(toastId) {
        for (var i = toastModel.count - 1; i >= 0; --i) {
            if (toastModel.get(i).toastId === toastId) {
                if (TqMotion.reduceAnimations) {
                    toastModel.remove(i)
                } else {
                    toastModel.setProperty(i, "closing", true)
                    toastModel.setProperty(i, "removeAt", Date.now() + TqMotion.toastExit + 20)
                }
                break
            }
        }
    }

    Timer {
        id: cleanupTimer
        interval: 80
        repeat: true
        onTriggered: {
            var now = Date.now()
            for (var i = toastModel.count - 1; i >= 0; --i) {
                var item = toastModel.get(i)
                if (!item.closing && item.expireAt <= now) {
                    if (TqMotion.reduceAnimations) {
                        toastModel.remove(i)
                    } else {
                        toastModel.setProperty(i, "closing", true)
                        toastModel.setProperty(i, "removeAt", now + TqMotion.toastExit + 20)
                    }
                } else if (item.closing && item.removeAt <= now) {
                    toastModel.remove(i)
                }
            }
            if (toastModel.count === 0) {
                stop()
            }
        }
    }

    Column {
        id: toastCol
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 16
        spacing: 8

        Repeater {
            model: toastModel
            delegate: Rectangle {
                id: toastItem
                required property double toastId
                required property string message
                required property string tone
                required property string actionLabel
                required property string actionId
                required property bool closing
                property real slideOffset: TqMotion.reduceAnimations ? 0 : 12

                radius: TqTheme.radiusMd
                implicitWidth: Math.min(host.width - 32, Math.max(190, row.implicitWidth + 24))
                implicitHeight: Math.max(40, row.implicitHeight + 16)
                opacity: TqMotion.reduceAnimations ? 1.0 : 0.0
                transform: Translate { y: toastItem.slideOffset }
                color: TqTheme.surface
                border.width: 1
                border.color: {
                    if (tone === "ok") return TqTheme.ok
                    if (tone === "warn") return TqTheme.warn
                    if (tone === "danger") return TqTheme.danger
                    return TqTheme.outline
                }

                Component.onCompleted: {
                    if (!TqMotion.reduceAnimations) {
                        enterAnim.restart()
                    }
                }

                onClosingChanged: {
                    if (closing && !TqMotion.reduceAnimations) {
                        exitAnim.restart()
                    }
                }

                ParallelAnimation {
                    id: enterAnim
                    NumberAnimation {
                        target: toastItem
                        property: "opacity"
                        from: 0.0
                        to: 1.0
                        duration: TqMotion.toastEnter
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: toastItem
                        property: "slideOffset"
                        from: 12
                        to: 0
                        duration: TqMotion.toastEnter
                        easing.type: Easing.OutCubic
                    }
                }

                ParallelAnimation {
                    id: exitAnim
                    NumberAnimation {
                        target: toastItem
                        property: "opacity"
                        to: 0.0
                        duration: TqMotion.toastExit
                        easing.type: Easing.InCubic
                    }
                    NumberAnimation {
                        target: toastItem
                        property: "slideOffset"
                        to: 8
                        duration: TqMotion.toastExit
                        easing.type: Easing.InCubic
                    }
                }

                RowLayout {
                    id: row
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 8
                        height: 8
                        radius: 4
                        color: {
                            if (toastItem.tone === "ok") return TqTheme.ok
                            if (toastItem.tone === "warn") return TqTheme.warn
                            if (toastItem.tone === "danger") return TqTheme.danger
                            return TqTheme.accent
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: toastItem.message
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 13
                        color: TqTheme.textPrimary
                        elide: Text.ElideRight
                    }

                    TqButton {
                        visible: toastItem.actionLabel.length > 0
                        text: toastItem.actionLabel
                        compact: true
                        variant: "ghost"
                        onClicked: {
                            var aid = toastItem.actionId
                            host.dismissById(toastItem.toastId)
                            host.actionTriggered(aid)
                        }
                    }
                }
            }
        }
    }
}
