import QtQuick
import QtQuick.Layouts
import QtQuick.Window

Item {
    id: stack

    property int _nextId: 1
    property var _layerMeta: ({})
    readonly property string _overlayId: "layer_stack_" + String(stack)
    readonly property int depth: layerModel.count
    readonly property bool active: depth > 0
    readonly property int topWidthHint: depth > 0 ? layerModel.get(depth - 1).widthHint : 440
    readonly property string topTitle: depth > 0 ? layerModel.get(depth - 1).title : ""

    property real _contentShift: 0
    property real _contentOpacity: 1.0
    property bool snapshotDuringTransition: !TqUiProfile.softwareRenderer

    onActiveFocusChanged: {
        if (activeFocus) focusScope.forceActiveFocus()
    }

    function _isInsideBox(item) {
        var cur = item
        while (cur) {
            if (cur === box) return true
            cur = cur.parent
        }
        return false
    }

    Connections {
        target: stack.Window.window
        enabled: stack.active && stack.Window.window !== null
        function onActiveFocusItemChanged() {
            if (!stack.active || TqOverlayManager.topPriority > 500) return
            var cur = stack.Window.activeFocusItem
            if (cur && !stack._isInsideBox(cur)) {
                stack._cycleFocus(false)
            }
        }
    }

    function _syncOverlayRegistration(prevItem) {
        if (active) {
            stack.z = TqOverlayManager.registerOverlay(_overlayId, stack, function() { stack.pop() }, 500, prevItem)
        } else {
            TqOverlayManager.unregisterOverlay(_overlayId)
        }
    }

    function _collectFocusables(rootItem, out) {
        if (!rootItem || !rootItem.visible || !rootItem.enabled) return
        if (rootItem.activeFocusOnTab) {
            out.push(rootItem)
        }
        var kids = rootItem.children
        for (var i = 0; i < kids.length; ++i) {
            _collectFocusables(kids[i], out)
        }
    }

    function _cycleFocus(backward) {
        var list = []
        _collectFocusables(box, list)
        if (list.length === 0) {
            focusScope.forceActiveFocus()
            return
        }
        var cur = stack.Window.activeFocusItem
        var idx = list.indexOf(cur)
        var nextIdx = backward
                      ? (idx <= 0 ? list.length - 1 : idx - 1)
                      : (idx < 0 || idx >= list.length - 1 ? 0 : idx + 1)
        list[nextIdx].forceActiveFocus()
    }

    Component.onDestruction: {
        box.layer.enabled = false
        TqOverlayManager.unregisterOverlay(_overlayId)
    }

    ListModel {
        id: layerModel
    }

    function openConfirm(title, body, confirmLabel, isDestructive, callback) {
        var wasInactive = layerModel.count === 0
        var prevItem = wasInactive && stack.Window.window ? stack.Window.activeFocusItem : null
        var lid = _nextId++
        _layerMeta[lid] = {
            onConfirm: callback || null
        }
        layerModel.append({
            lid: lid,
            kind: "confirm",
            title: title || "",
            body: body || "",
            confirmText: confirmLabel || "确认",
            cancelText: "取消",
            destructive: !!isDestructive,
            widthHint: 420
        })
        if (wasInactive) _syncOverlayRegistration(prevItem)
        _playSlide(1)
        focusScope.forceActiveFocus()
    }

    function push(title, component, props, widthHint) {
        var wasInactive = layerModel.count === 0
        var prevItem = wasInactive && stack.Window.window ? stack.Window.activeFocusItem : null
        var lid = _nextId++
        _layerMeta[lid] = {
            component: component || null,
            props: props || {}
        }
        layerModel.append({
            lid: lid,
            kind: "custom",
            title: title || "",
            body: "",
            confirmText: "",
            cancelText: "",
            destructive: false,
            widthHint: widthHint || 480
        })
        if (wasInactive) _syncOverlayRegistration(prevItem)
        _playSlide(1)
        focusScope.forceActiveFocus()
    }

    function pop() {
        if (layerModel.count <= 1) {
            close()
            return
        }
        var lastIdx = layerModel.count - 1
        var lid = layerModel.get(lastIdx).lid
        delete _layerMeta[lid]
        layerModel.remove(lastIdx)
        _playSlide(-1)
        focusScope.forceActiveFocus()
    }

    function close() {
        _layerMeta = ({})
        layerModel.clear()
        _syncOverlayRegistration(null)
    }

    function _playSlide(dir) {
        if (TqMotion.reduceAnimations || layerModel.count <= 1) {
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

    readonly property bool _canSnapshot: snapshotDuringTransition
                                         && !TqUiProfile.softwareRenderer
                                         && GraphicsInfo.api !== GraphicsInfo.Software
                                         && GraphicsInfo.api !== GraphicsInfo.Unknown

    ParallelAnimation {
        id: slideInAnim
        onRunningChanged: {
            if (stack._canSnapshot) {
                box.layer.enabled = running
            } else if (box.layer.enabled) {
                box.layer.enabled = false
            }
        }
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
        Keys.onEscapePressed: function(event) {
            if (!TqOverlayManager.handleEscape()) {
                stack.pop()
            }
            event.accepted = true
        }
        Keys.onTabPressed: function(event) {
            if (!stack.active) return
            TqOverlayManager.markKeyboardNav()
            stack._cycleFocus(false)
            event.accepted = true
        }
        Keys.onBacktabPressed: function(event) {
            if (!stack.active) return
            TqOverlayManager.markKeyboardNav()
            stack._cycleFocus(true)
            event.accepted = true
        }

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
            width: Math.min(parent.width - 48, stack.topWidthHint)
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

            TqElevation {
                level: stack.active ? "lg" : "none"
            }

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                id: boxCol
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    TqIconButton {
                        visible: stack.depth > 1
                        iconName: "back"
                        variant: "ghost"
                        implicitWidth: 34
                        implicitHeight: 32
                        onClicked: stack.pop()
                    }

                    Text {
                        Layout.fillWidth: true
                        text: stack.topTitle
                        font.family: TqTheme.fontFamily
                        font.pixelSize: TqTheme.sp(16)
                        font.weight: Font.DemiBold
                        color: TqTheme.textPrimary
                        elide: Text.ElideRight
                    }

                    TqIconButton {
                        iconName: "close"
                        variant: "ghost"
                        implicitWidth: 32
                        implicitHeight: 32
                        onClicked: stack.close()
                    }
                }

                Item {
                    id: bodyContainer
                    readonly property Item topDelegate: (stack.depth > 0 && stack.depth <= layerRepeater.count)
                                                        ? layerRepeater.itemAt(stack.depth - 1)
                                                        : null
                    Layout.fillWidth: true
                    implicitHeight: topDelegate ? topDelegate.implicitHeight : 0
                    clip: true

                    Item {
                        width: parent.width
                        height: parent.height
                        opacity: stack._contentOpacity
                        transform: Translate { x: stack._contentShift }

                        Repeater {
                            id: layerRepeater
                            model: layerModel
                            delegate: Item {
                                id: layerSlot
                                required property int index
                                required property int lid
                                required property string kind
                                required property string title
                                required property string body
                                required property string confirmText
                                required property string cancelText
                                required property bool destructive

                                readonly property bool isTop: index === stack.depth - 1
                                readonly property var meta: stack._layerMeta[lid] || ({})

                                width: bodyContainer.width
                                implicitHeight: kind === "custom" ? customLoader.implicitHeight : confirmBodyCol.implicitHeight
                                visible: isTop
                                enabled: isTop

                                ColumnLayout {
                                    id: confirmBodyCol
                                    visible: layerSlot.kind === "confirm"
                                    width: parent.width
                                    spacing: 14

                                    Text {
                                        Layout.fillWidth: true
                                        text: layerSlot.body
                                        font.family: TqTheme.fontFamily
                                        font.pixelSize: TqTheme.sp(13)
                                        color: TqTheme.textMuted
                                        wrapMode: Text.WordWrap
                                        lineHeight: 1.35
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10

                                        Item { Layout.fillWidth: true }

                                        TqButton {
                                            text: layerSlot.cancelText || "取消"
                                            variant: "tonal"
                                            onClicked: stack.pop()
                                        }

                                        TqButton {
                                            text: layerSlot.confirmText || "确认"
                                            variant: layerSlot.destructive ? "danger" : "primary"
                                            onClicked: {
                                                var fn = layerSlot.meta.onConfirm || null
                                                stack.close()
                                                if (fn) fn()
                                            }
                                        }
                                    }
                                }

                                Loader {
                                    id: customLoader
                                    visible: layerSlot.kind === "custom"
                                    width: parent.width
                                    sourceComponent: (layerSlot.kind === "custom" && layerSlot.meta.component)
                                                     ? layerSlot.meta.component
                                                     : null
                                    onLoaded: {
                                        if (item && layerSlot.meta.props) {
                                            var p = layerSlot.meta.props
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
    }
}
