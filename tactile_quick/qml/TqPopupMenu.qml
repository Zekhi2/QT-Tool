import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import QtQuick.Window

Item {
    id: popup

    // Array of { type?: "separator", label?, icon?, iconName?, value?, checked?, toggle?, submenu?: [...], badge?, badgeTone?, destructive? }
    property var items: []
    property string footerText: ""
    property bool opened: false
    property real anchorX: 16
    property real anchorY: 16
    property int menuWidth: 210
    property int subMenuWidth: 200
    property int _origin: Item.TopLeft
    readonly property string _overlayId: "popup_menu_" + String(popup)

    property int focusedIndex: -1
    property int activeSubParentIndex: -1
    property int subFocusedIndex: -1
    property var subItems: []
    property int _pendingSubParent: -1

    signal itemTriggered(var value, int index)

    Component.onDestruction: TqOverlayManager.unregisterOverlay(_overlayId)

    function openAt(px, py) {
        subOpenTimer.stop()
        subCloseTimer.stop()
        focusedIndex = -1
        activeSubParentIndex = -1
        subFocusedIndex = -1
        subItems = []

        var clampedX = Math.max(8, Math.min(width - menuWidth - 8, px))
        var cardH = Math.max(48, menuCard.implicitHeight)
        var clampedY = Math.max(8, Math.min(height - cardH - 8, py))
        var flipX = px > clampedX + 2
        var flipY = py > clampedY + 2
        if (flipX && flipY) _origin = Item.BottomRight
        else if (flipX) _origin = Item.TopRight
        else if (flipY) _origin = Item.BottomLeft
        else _origin = Item.TopLeft

        anchorX = clampedX
        anchorY = clampedY
        var prev = popup.Window.window ? popup.Window.activeFocusItem : null
        popup.z = TqOverlayManager.registerOverlay(_overlayId, popup, function() { popup.close() }, 700, prev)
        opened = true
        focusCatcher.forceActiveFocus()
    }

    function close() {
        subOpenTimer.stop()
        subCloseTimer.stop()
        if (opened) {
            opened = false
            TqOverlayManager.unregisterOverlay(_overlayId)
        }
        activeSubParentIndex = -1
        subFocusedIndex = -1
        focusedIndex = -1
    }

    function isActionable(idx) {
        return idx >= 0 && idx < items.length && items[idx].type !== "separator"
    }

    function moveFocus(delta) {
        if (subFocusedIndex >= 0 && subItems.length > 0) {
            subFocusedIndex = (subFocusedIndex + delta + subItems.length) % subItems.length
            return
        }
        if (!items || items.length === 0) return
        var idx = focusedIndex
        for (var step = 0; step < items.length; ++step) {
            idx = (idx + delta + items.length) % items.length
            if (isActionable(idx)) {
                focusedIndex = idx
                return
            }
        }
    }

    function openSubmenuFor(idx, focusChild) {
        subOpenTimer.stop()
        subCloseTimer.stop()
        if (!isActionable(idx)) return
        var item = items[idx]
        if (item.submenu && item.submenu.length > 0) {
            activeSubParentIndex = idx
            subItems = item.submenu
            subFocusedIndex = focusChild ? 0 : -1
        } else {
            activeSubParentIndex = -1
            subFocusedIndex = -1
            subItems = []
        }
    }

    function activateItem(item, idx) {
        if (!item || item.type === "separator") return
        if (item.submenu && item.submenu.length > 0) {
            openSubmenuFor(idx, true)
            return
        }
        var val = item.value !== undefined ? item.value : item.label
        if (!item.toggle || item.keepOpen === false) {
            popup.close()
        }
        popup.itemTriggered(val, idx)
    }

    function activateFocused() {
        if (popup.subFocusedIndex >= 0 && popup.subFocusedIndex < popup.subItems.length) {
            var subIt = popup.subItems[popup.subFocusedIndex]
            var sVal = subIt.value !== undefined ? subIt.value : subIt.label
            popup.close()
            popup.itemTriggered(sVal, popup.subFocusedIndex)
        } else if (popup.isActionable(popup.focusedIndex)) {
            popup.activateItem(popup.items[popup.focusedIndex], popup.focusedIndex)
        }
    }

    Timer {
        id: subOpenTimer
        interval: 120
        onTriggered: popup.openSubmenuFor(popup._pendingSubParent, false)
    }

    Timer {
        id: subCloseTimer
        interval: 180
        onTriggered: {
            popup.activeSubParentIndex = -1
            popup.subFocusedIndex = -1
            popup.subItems = []
        }
    }

    visible: opened || menuCard.opacity > 0.01
    z: 880

    FocusScope {
        id: focusCatcher
        anchors.fill: parent
        Keys.onEscapePressed: popup.close()
        Keys.onUpPressed: popup.moveFocus(-1)
        Keys.onDownPressed: popup.moveFocus(1)
        Keys.onRightPressed: popup.openSubmenuFor(popup.focusedIndex, true)
        Keys.onLeftPressed: {
            popup.activeSubParentIndex = -1
            popup.subFocusedIndex = -1
            popup.subItems = []
        }
        Keys.onReturnPressed: popup.activateFocused()
        Keys.onEnterPressed: popup.activateFocused()

        MouseArea {
            anchors.fill: parent
            enabled: popup.opened
            onClicked: popup.close()
        }

        // Primary menu card
        Rectangle {
            id: menuCard
            x: popup.anchorX
            y: popup.anchorY
            width: popup.menuWidth
            implicitHeight: menuCol.implicitHeight + 12
            radius: TqTheme.radiusMd
            color: TqTheme.surface
            border.width: 1
            border.color: TqTheme.outline

            opacity: popup.opened ? 1.0 : 0.0
            scale: popup.opened ? 1.0 : 0.88
            transformOrigin: popup._origin

            Behavior on opacity { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }

            TqElevation {
                level: popup.opened ? "md" : "none"
            }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: menuCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                spacing: 2

                Repeater {
                    id: mainRepeater
                    model: popup.items
                    delegate: Item {
                        id: slotItem
                        required property int index
                        required property var modelData
                        readonly property bool isSep: modelData.type === "separator"

                        Layout.fillWidth: true
                        implicitHeight: isSep ? 9 : Math.max(36, TqUiProfile.touchMinHeight - 2)

                        Rectangle {
                            visible: slotItem.isSep
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            height: 1
                            color: TqTheme.divider
                        }

                        T.AbstractButton {
                            id: rowBtn
                            visible: !slotItem.isSep
                            anchors.fill: parent
                            hoverEnabled: TqUiProfile.hasHover

                            onHoveredChanged: {
                                if (hovered && TqUiProfile.hasHover) {
                                    popup.focusedIndex = slotItem.index
                                    popup.subFocusedIndex = -1
                                    if (slotItem.modelData.submenu && slotItem.modelData.submenu.length > 0) {
                                        subCloseTimer.stop()
                                        popup._pendingSubParent = slotItem.index
                                        subOpenTimer.restart()
                                    } else {
                                        subOpenTimer.stop()
                                        if (popup.activeSubParentIndex >= 0) {
                                            subCloseTimer.restart()
                                        }
                                    }
                                }
                            }
                            onPressed: rowRipple.trigger(pressX, pressY)
                            onReleased: rowRipple.release()
                            onCanceled: rowRipple.release()
                            onClicked: popup.activateItem(slotItem.modelData, slotItem.index)

                            background: Rectangle {
                                radius: TqTheme.radiusSm
                                color: {
                                    if (rowBtn.down) return TqTheme.surfacePressed
                                    if ((rowBtn.hovered && TqUiProfile.hasHover)
                                        || popup.focusedIndex === slotItem.index
                                        || popup.activeSubParentIndex === slotItem.index) {
                                        return TqTheme.surfaceHover
                                    }
                                    return "transparent"
                                }
                                Behavior on color { ColorAnimation { duration: TqMotion.fast } }

                                TqRipple {
                                    id: rowRipple
                                    anchors.fill: parent
                                }
                            }

                            contentItem: RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                TqIcon {
                                    visible: !!(slotItem.modelData.iconName && slotItem.modelData.iconName.length > 0)
                                    name: slotItem.modelData.iconName || ""
                                    size: TqTheme.sp(16)
                                    color: slotItem.modelData.destructive ? TqTheme.danger : TqTheme.textMuted
                                    Layout.preferredWidth: 18
                                }

                                Text {
                                    visible: !(slotItem.modelData.iconName && slotItem.modelData.iconName.length > 0)
                                             && !!(slotItem.modelData.icon && slotItem.modelData.icon.length > 0)
                                    text: slotItem.modelData.icon || ""
                                    font.family: TqTheme.fontFamily
                                    font.pixelSize: TqTheme.sp(14)
                                    color: slotItem.modelData.destructive ? TqTheme.danger : TqTheme.textMuted
                                    Layout.preferredWidth: 18
                                    horizontalAlignment: Text.AlignHCenter
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: slotItem.modelData.label || ""
                                    font.family: TqTheme.fontFamily
                                    font.pixelSize: TqTheme.sp(13)
                                    color: slotItem.modelData.destructive ? TqTheme.danger : TqTheme.textPrimary
                                    elide: Text.ElideRight
                                }

                                TqBadge {
                                    visible: slotItem.modelData.badge !== undefined && String(slotItem.modelData.badge).length > 0
                                    text: slotItem.modelData.badge !== undefined ? String(slotItem.modelData.badge) : ""
                                    tone: slotItem.modelData.badgeTone || "accent"
                                    implicitHeight: 20
                                }

                                Rectangle {
                                    visible: !!slotItem.modelData.toggle
                                    implicitWidth: 34
                                    implicitHeight: 18
                                    radius: 9
                                    color: slotItem.modelData.checked ? TqTheme.accent : TqTheme.badgeMutedBg
                                    Behavior on color { ColorAnimation { duration: TqMotion.fast } }

                                    Rectangle {
                                        width: 14
                                        height: 14
                                        radius: 7
                                        y: 2
                                        x: slotItem.modelData.checked ? parent.width - width - 2 : 2
                                        color: TqTheme.accentText
                                        Behavior on x { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }
                                    }
                                }

                                TqIcon {
                                    visible: !slotItem.modelData.toggle && !!slotItem.modelData.checked
                                    name: "check"
                                    size: TqTheme.sp(14)
                                    strokeWidth: 2.3
                                    color: TqTheme.accent
                                }

                                TqIcon {
                                    visible: !!(slotItem.modelData.submenu && slotItem.modelData.submenu.length > 0)
                                    name: "chevron-right"
                                    size: TqTheme.sp(14)
                                    color: TqTheme.textMuted
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    visible: popup.footerText.length > 0
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    height: 1
                    color: TqTheme.divider
                }

                Text {
                    visible: popup.footerText.length > 0
                    Layout.fillWidth: true
                    Layout.leftMargin: 10
                    Layout.rightMargin: 10
                    Layout.topMargin: 4
                    Layout.bottomMargin: 2
                    text: popup.footerText
                    font.family: TqTheme.fontFamily
                    font.pixelSize: TqTheme.sp(12)
                    color: TqTheme.textMuted
                    elide: Text.ElideRight
                }
            }
        }

        // Secondary cascading submenu card
        Rectangle {
            id: subMenuCard
            readonly property bool subVisible: popup.opened && popup.activeSubParentIndex >= 0 && popup.subItems.length > 0
            readonly property Item anchorRow: (popup.activeSubParentIndex >= 0 && popup.activeSubParentIndex < mainRepeater.count)
                                             ? mainRepeater.itemAt(popup.activeSubParentIndex)
                                             : null
            readonly property bool flipLeft: (menuCard.x + menuCard.width + 6 + popup.subMenuWidth) > (popup.width - 8)

            visible: subVisible || opacity > 0.01
            x: flipLeft ? Math.max(8, menuCard.x - popup.subMenuWidth - 6) : (menuCard.x + menuCard.width + 6)
            y: {
                var baseY = anchorRow ? (menuCard.y + 6 + anchorRow.y) : menuCard.y
                return Math.max(8, Math.min(popup.height - implicitHeight - 8, baseY))
            }
            width: popup.subMenuWidth
            implicitHeight: subCol.implicitHeight + 12
            radius: TqTheme.radiusMd
            color: TqTheme.surface
            border.width: 1
            border.color: TqTheme.outline

            opacity: subVisible ? 1.0 : 0.0
            scale: subVisible ? 1.0 : 0.88
            transformOrigin: flipLeft ? Item.TopRight : Item.TopLeft

            Behavior on opacity { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }

            TqElevation {
                level: subMenuCard.subVisible ? "md" : "none"
            }

            HoverHandler {
                onHoveredChanged: {
                    if (hovered) {
                        subCloseTimer.stop()
                    }
                }
            }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                id: subCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                spacing: 2

                Repeater {
                    model: popup.subItems
                    delegate: T.AbstractButton {
                        id: subBtn
                        required property int index
                        required property var modelData

                        hoverEnabled: TqUiProfile.hasHover
                        Layout.fillWidth: true
                        implicitHeight: Math.max(34, TqUiProfile.touchMinHeight - 4)

                        onHoveredChanged: {
                            if (hovered && TqUiProfile.hasHover) {
                                subCloseTimer.stop()
                                popup.subFocusedIndex = subBtn.index
                            }
                        }
                        onPressed: subRipple.trigger(pressX, pressY)
                        onReleased: subRipple.release()
                        onCanceled: subRipple.release()
                        onClicked: {
                            var val = modelData.value !== undefined ? modelData.value : modelData.label
                            popup.close()
                            popup.itemTriggered(val, index)
                        }

                        background: Rectangle {
                            radius: TqTheme.radiusSm
                            color: {
                                if (subBtn.down) return TqTheme.surfacePressed
                                if ((subBtn.hovered && TqUiProfile.hasHover) || popup.subFocusedIndex === subBtn.index) {
                                    return TqTheme.surfaceHover
                                }
                                return "transparent"
                            }
                            Behavior on color { ColorAnimation { duration: TqMotion.fast } }

                            TqRipple {
                                id: subRipple
                                anchors.fill: parent
                            }
                        }

                        contentItem: RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            TqIcon {
                                visible: !!(subBtn.modelData.iconName && subBtn.modelData.iconName.length > 0)
                                name: subBtn.modelData.iconName || ""
                                size: TqTheme.sp(15)
                                color: subBtn.modelData.destructive ? TqTheme.danger : TqTheme.textMuted
                                Layout.preferredWidth: 18
                            }

                            Text {
                                visible: !(subBtn.modelData.iconName && subBtn.modelData.iconName.length > 0)
                                         && !!(subBtn.modelData.icon && subBtn.modelData.icon.length > 0)
                                text: subBtn.modelData.icon || ""
                                font.family: TqTheme.fontFamily
                                font.pixelSize: TqTheme.sp(13)
                                color: subBtn.modelData.destructive ? TqTheme.danger : TqTheme.textMuted
                                Layout.preferredWidth: 18
                                horizontalAlignment: Text.AlignHCenter
                            }

                            Text {
                                Layout.fillWidth: true
                                text: subBtn.modelData.label || ""
                                font.family: TqTheme.fontFamily
                                font.pixelSize: TqTheme.sp(13)
                                color: subBtn.modelData.destructive ? TqTheme.danger : TqTheme.textPrimary
                                elide: Text.ElideRight
                            }

                            TqIcon {
                                visible: !!subBtn.modelData.checked
                                name: "check"
                                size: TqTheme.sp(14)
                                strokeWidth: 2.3
                                color: TqTheme.accent
                            }
                        }
                    }
                }
            }
        }
    }
}
