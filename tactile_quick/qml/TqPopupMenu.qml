import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

Item {
    id: popup

    // Array of { type?: "separator", label?, icon?, value?, checked?, toggle?, submenu?: [...], badge?, badgeTone?, destructive? }
    property var items: []
    property string footerText: ""
    property bool opened: false
    property real anchorX: 16
    property real anchorY: 16
    property int menuWidth: 210
    property int subMenuWidth: 200

    property int focusedIndex: -1
    property int activeSubParentIndex: -1
    property var subItems: []

    signal itemTriggered(var value, int index)

    function openAt(px, py) {
        focusedIndex = -1
        activeSubParentIndex = -1
        subItems = []
        anchorX = Math.max(8, Math.min(width - menuWidth - 8, px))
        anchorY = Math.max(8, Math.min(height - menuCard.implicitHeight - 8, py))
        opened = true
        focusCatcher.forceActiveFocus()
    }

    function close() {
        opened = false
        activeSubParentIndex = -1
        focusedIndex = -1
    }

    function isActionable(idx) {
        return idx >= 0 && idx < items.length && items[idx].type !== "separator"
    }

    function moveFocus(delta) {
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

    function openSubmenuFor(idx) {
        if (!isActionable(idx)) return
        var item = items[idx]
        if (item.submenu && item.submenu.length > 0) {
            activeSubParentIndex = idx
            subItems = item.submenu
        } else {
            activeSubParentIndex = -1
            subItems = []
        }
    }

    function activateItem(item, idx) {
        if (!item || item.type === "separator") return
        if (item.submenu && item.submenu.length > 0) {
            openSubmenuFor(idx)
            return
        }
        var val = item.value !== undefined ? item.value : item.label
        if (!item.toggle || item.keepOpen === false) {
            popup.close()
        }
        popup.itemTriggered(val, idx)
    }

    visible: opened || menuCard.opacity > 0.01
    z: 880

    FocusScope {
        id: focusCatcher
        anchors.fill: parent
        Keys.onEscapePressed: popup.close()
        Keys.onUpPressed: popup.moveFocus(-1)
        Keys.onDownPressed: popup.moveFocus(1)
        Keys.onRightPressed: popup.openSubmenuFor(popup.focusedIndex)
        Keys.onLeftPressed: {
            popup.activeSubParentIndex = -1
            popup.subItems = []
        }
        Keys.onReturnPressed: {
            if (popup.isActionable(popup.focusedIndex)) {
                popup.activateItem(popup.items[popup.focusedIndex], popup.focusedIndex)
            }
        }
        Keys.onEnterPressed: {
            if (popup.isActionable(popup.focusedIndex)) {
                popup.activateItem(popup.items[popup.focusedIndex], popup.focusedIndex)
            }
        }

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
            scale: popup.opened ? 1.0 : 0.94
            transformOrigin: Item.TopLeft

            Behavior on opacity { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }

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
                                    if (slotItem.modelData.submenu && slotItem.modelData.submenu.length > 0) {
                                        popup.openSubmenuFor(slotItem.index)
                                    } else {
                                        popup.activeSubParentIndex = -1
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

                                Text {
                                    visible: !!(slotItem.modelData.icon && slotItem.modelData.icon.length > 0)
                                    text: slotItem.modelData.icon || ""
                                    font.family: TqTheme.fontFamily
                                    font.pixelSize: 14
                                    color: slotItem.modelData.destructive ? TqTheme.danger : TqTheme.textMuted
                                    Layout.preferredWidth: 18
                                    horizontalAlignment: Text.AlignHCenter
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: slotItem.modelData.label || ""
                                    font.family: TqTheme.fontFamily
                                    font.pixelSize: 13
                                    color: slotItem.modelData.destructive ? TqTheme.danger : TqTheme.textPrimary
                                    elide: Text.ElideRight
                                }

                                TqBadge {
                                    visible: slotItem.modelData.badge !== undefined && String(slotItem.modelData.badge).length > 0
                                    text: slotItem.modelData.badge !== undefined ? String(slotItem.modelData.badge) : ""
                                    tone: slotItem.modelData.badgeTone || "accent"
                                    implicitHeight: 20
                                }

                                // Compact toggle pill for toggleable items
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

                                Text {
                                    visible: !slotItem.modelData.toggle && !!slotItem.modelData.checked
                                    text: "✓"
                                    font.family: TqTheme.fontFamily
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: TqTheme.accent
                                }

                                Text {
                                    visible: !!(slotItem.modelData.submenu && slotItem.modelData.submenu.length > 0)
                                    text: "›"
                                    font.family: TqTheme.fontFamily
                                    font.pixelSize: 16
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
                    font.pixelSize: 12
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
            scale: subVisible ? 1.0 : 0.95
            transformOrigin: flipLeft ? Item.TopRight : Item.TopLeft

            Behavior on opacity { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }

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
                            color: subBtn.down
                                   ? TqTheme.surfacePressed
                                   : ((subBtn.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent")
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

                            Text {
                                visible: !!(subBtn.modelData.icon && subBtn.modelData.icon.length > 0)
                                text: subBtn.modelData.icon || ""
                                font.family: TqTheme.fontFamily
                                font.pixelSize: 13
                                color: subBtn.modelData.destructive ? TqTheme.danger : TqTheme.textMuted
                                Layout.preferredWidth: 18
                                horizontalAlignment: Text.AlignHCenter
                            }

                            Text {
                                Layout.fillWidth: true
                                text: subBtn.modelData.label || ""
                                font.family: TqTheme.fontFamily
                                font.pixelSize: 13
                                color: subBtn.modelData.destructive ? TqTheme.danger : TqTheme.textPrimary
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: !!subBtn.modelData.checked
                                text: "✓"
                                font.family: TqTheme.fontFamily
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: TqTheme.accent
                            }
                        }
                    }
                }
            }
        }
    }
}
