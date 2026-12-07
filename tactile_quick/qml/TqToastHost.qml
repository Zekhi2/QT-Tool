import QtQuick
import QtQuick.Layouts

Item {
    id: host

    z: 950
    implicitHeight: toastCol.implicitHeight
    property double _lastTickMs: 0

    signal actionTriggered(string actionId)

    ListModel {
        id: toastModel
    }

    function show(message, tone, durationMs, actionLabel, actionId, showCountdown) {
        var ttl = durationMs || 2600
        var id = Date.now() + Math.floor(Math.random() * 10000)
        var hasAction = !!(actionLabel && actionLabel.length > 0)
        var withCountdown = (showCountdown !== undefined) ? !!showCountdown : hasAction
        toastModel.append({
            toastId: id,
            message: message,
            tone: tone || "neutral",
            actionLabel: actionLabel || "",
            actionId: actionId || "",
            showCountdown: withCountdown,
            totalMs: ttl,
            remainingMs: ttl,
            paused: false,
            closing: false,
            removeAt: Date.now() + ttl + TqMotion.toastExit + 40
        })
        while (toastModel.count > 4) {
            toastModel.remove(0)
        }
        _lastTickMs = Date.now()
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
            var dt = host._lastTickMs > 0 ? Math.max(0, Math.min(250, now - host._lastTickMs)) : 80
            host._lastTickMs = now

            for (var i = toastModel.count - 1; i >= 0; --i) {
                var item = toastModel.get(i)
                if (!item.closing) {
                    if (!item.paused) {
                        var rem = item.remainingMs - dt
                        toastModel.setProperty(i, "remainingMs", Math.max(0, rem))
                        if (rem <= 0) {
                            if (TqMotion.reduceAnimations) {
                                toastModel.remove(i)
                            } else {
                                toastModel.setProperty(i, "closing", true)
                                toastModel.setProperty(i, "removeAt", now + TqMotion.toastExit + 20)
                            }
                        }
                    }
                } else if (item.removeAt <= now) {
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
                required property int index
                required property double toastId
                required property string message
                required property string tone
                required property string actionLabel
                required property string actionId
                required property bool showCountdown
                required property double totalMs
                required property double remainingMs
                required property bool paused
                required property bool closing
                property real slideOffset: TqMotion.reduceAnimations ? 0 : 12
                property real swipeX: 0
                property bool _swiping: false

                readonly property color toneColor: {
                    if (tone === "ok") return TqTheme.ok
                    if (tone === "warn") return TqTheme.warn
                    if (tone === "danger") return TqTheme.danger
                    return TqTheme.accent
                }

                radius: TqTheme.radiusMd
                implicitWidth: Math.min(host.width - 32, Math.max(200, row.implicitWidth + 24))
                implicitHeight: Math.max(42, row.implicitHeight + 16)
                opacity: TqMotion.reduceAnimations ? 1.0 : 0.0
                transform: Translate { x: toastItem.swipeX; y: toastItem.slideOffset }
                color: TqTheme.surface
                border.width: 1
                border.color: {
                    if (tone === "ok") return TqTheme.ok
                    if (tone === "warn") return TqTheme.warn
                    if (tone === "danger") return TqTheme.danger
                    return TqTheme.outline
                }

                Behavior on swipeX {
                    enabled: !toastItem._swiping
                    NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic }
                }

                TqElevation {
                    level: toastItem.closing ? "none" : "md"
                }

                HoverHandler {
                    onHoveredChanged: {
                        if (toastItem.index >= 0 && toastItem.index < toastModel.count) {
                            toastModel.setProperty(toastItem.index, "paused", hovered)
                        }
                    }
                }

                DragHandler {
                    target: null
                    yAxis.enabled: false
                    onActiveChanged: {
                        if (active) {
                            toastItem._swiping = true
                        } else {
                            toastItem._swiping = false
                            if (toastItem.swipeX > 56) {
                                toastItem.swipeX = 120
                                host.dismissById(toastItem.toastId)
                            } else {
                                toastItem.swipeX = 0
                            }
                        }
                    }
                    onTranslationChanged: {
                        if (active) {
                            toastItem.swipeX = Math.max(0, translation.x)
                        }
                    }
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

                    Item {
                        visible: toastItem.showCountdown
                        implicitWidth: 26
                        implicitHeight: 26

                        TqRadialProgress {
                            anchors.fill: parent
                            strokeWidth: 2.5
                            activeColor: toastItem.toneColor
                            value: toastItem.totalMs > 0 ? Math.max(0, toastItem.remainingMs / toastItem.totalMs) : 0
                        }

                        Text {
                            anchors.centerIn: parent
                            text: String(Math.max(1, Math.ceil(toastItem.remainingMs / 1000)))
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: TqTheme.sp(10)
                            font.weight: Font.Bold
                            color: toastItem.toneColor
                        }
                    }

                    Rectangle {
                        visible: !toastItem.showCountdown
                        width: 8
                        height: 8
                        radius: 4
                        color: toastItem.toneColor
                    }

                    Text {
                        Layout.fillWidth: true
                        text: toastItem.message
                        font.family: TqTheme.fontFamily
                        font.pixelSize: TqTheme.sp(13)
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
