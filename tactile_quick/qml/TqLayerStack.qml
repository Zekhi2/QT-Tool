import QtQuick
import QtQuick.Layouts

Item {
    id: stack

    property var _layers: []
    readonly property int depth: _layers.length
    readonly property bool active: depth > 0
    readonly property var topLayer: depth > 0 ? _layers[depth - 1] : null

    property real _contentShift: 0
    property real _contentOpacity: 1.0

    function openConfirm(title, body, confirmLabel, isDestructive, callback) {
        var next = _layers.slice()
        next.push({
            kind: "confirm",
            title: title || "",
            body: body || "",
            confirmText: confirmLabel || "确认",
            cancelText: "取消",
            destructive: !!isDestructive,
            onConfirm: callback || null,
            widthHint: 420
        })
        _layers = next
        _playSlide(1)
        focusScope.forceActiveFocus()
    }

    function push(title, component, props, widthHint) {
        var next = _layers.slice()
        next.push({
            kind: "custom",
            title: title || "",
            component: component,
            props: props || {},
            widthHint: widthHint || 480
        })
        _layers = next
        _playSlide(1)
        focusScope.forceActiveFocus()
    }

    function pop() {
        if (_layers.length <= 1) {
            close()
            return
        }
        var next = _layers.slice(0, _layers.length - 1)
        _layers = next
        _playSlide(-1)
    }

    function close() {
        _layers = []
    }

    function _playSlide(dir) {
        if (TqMotion.reduceAnimations || _layers.length <= 1) {
            _contentShift = 0
            _contentOpacity = 1.0
            return
        }
        slideInAnim.stop()
        _contentShift = dir * 24
        _contentOpacity = 0.0
        slideInAnim.restart()
    }

    visible: active || scrim.opacity > 0.01
    z: 900

    ParallelAnimation {
        id: slideInAnim
        NumberAnimation {
            target: stack
            property: "_contentShift"
            to: 0
            duration: TqMotion.page
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: stack
            property: "_contentOpacity"
            to: 1.0
            duration: TqMotion.normal
            easing.type: Easing.OutCubic
        }
    }

    FocusScope {
        id: focusScope
        anchors.fill: parent
        Keys.onEscapePressed: stack.pop()

        Rectangle {
            id: scrim
            anchors.fill: parent
            color: TqTheme.overlayScrim
            opacity: stack.active ? 1.0 : 0.0

            Behavior on opacity {
                NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
            }

            MouseArea {
                anchors.fill: parent
                enabled: stack.active
                onClicked: stack.close()
            }
        }

        Rectangle {
            id: box
            width: Math.min(parent.width - 48, stack.topLayer ? (stack.topLayer.widthHint || 440) : 440)
            implicitHeight: boxCol.implicitHeight + 36
            anchors.centerIn: parent
            radius: TqTheme.radiusLg
            color: TqTheme.surface
            border.width: 1
            border.color: TqTheme.outline
            opacity: stack.active ? 1.0 : 0.0
            scale: stack.active ? 1.0 : 0.93

            Behavior on opacity {
                NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
            }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                id: boxCol
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // Header bar with back button when depth > 1
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    TqButton {
                        visible: stack.depth > 1
                        text: "←"
                        compact: true
                        variant: "ghost"
                        implicitWidth: 34
                        onClicked: stack.pop()
                    }

                    Text {
                        Layout.fillWidth: true
                        text: stack.topLayer ? stack.topLayer.title : ""
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        color: TqTheme.textPrimary
                        elide: Text.ElideRight
                    }

                    TqButton {
                        text: "✕"
                        compact: true
                        variant: "ghost"
                        implicitWidth: 32
                        onClicked: stack.close()
                    }
                }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: bodyContent.implicitHeight
                    clip: true

                    Item {
                        id: bodyContent
                        width: parent.width
                        implicitHeight: stack.topLayer && stack.topLayer.kind === "custom"
                                        ? customLoader.implicitHeight
                                        : confirmBodyCol.implicitHeight
                        opacity: stack._contentOpacity
                        transform: Translate { x: stack._contentShift }

                        // Confirm body
                        ColumnLayout {
                            id: confirmBodyCol
                            visible: !!stack.topLayer && stack.topLayer.kind === "confirm"
                            width: parent.width
                            spacing: 14

                            Text {
                                Layout.fillWidth: true
                                text: (stack.topLayer && stack.topLayer.body) ? stack.topLayer.body : ""
                                font.family: TqTheme.fontFamily
                                font.pixelSize: 13
                                color: TqTheme.textMuted
                                wrapMode: Text.WordWrap
                                lineHeight: 1.35
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Item { Layout.fillWidth: true }

                                TqButton {
                                    text: (stack.topLayer && stack.topLayer.cancelText) ? stack.topLayer.cancelText : "取消"
                                    variant: "tonal"
                                    onClicked: stack.pop()
                                }

                                TqButton {
                                    text: (stack.topLayer && stack.topLayer.confirmText) ? stack.topLayer.confirmText : "确认"
                                    variant: (stack.topLayer && stack.topLayer.destructive) ? "danger" : "primary"
                                    onClicked: {
                                        var fn = stack.topLayer ? stack.topLayer.onConfirm : null
                                        stack.close()
                                        if (fn) fn()
                                    }
                                }
                            }
                        }

                        // Arbitrary custom component body
                        Loader {
                            id: customLoader
                            visible: !!stack.topLayer && stack.topLayer.kind === "custom"
                            width: parent.width
                            sourceComponent: (stack.topLayer && stack.topLayer.kind === "custom") ? stack.topLayer.component : null
                            onLoaded: {
                                if (item && stack.topLayer && stack.topLayer.props) {
                                    var p = stack.topLayer.props
                                    for (var k in p) {
                                        if (item.hasOwnProperty(k)) {
                                            item[k] = p[k]
                                        }
                                    }
                                }
                                if (item && item.hasOwnProperty("layerHost")) {
                                    item.layerHost = stack
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
