import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Templates as T
import QtQuick.Window

ColumnLayout {
    id: root

    // Array of string OR { label: string, value?: any }
    property var items: []
    property bool multiSelect: false
    property bool searchable: true
    property int currentIndex: -1
    property var selectedValues: []
    property string placeholderText: "选择..."
    property string searchPlaceholder: "筛选..."
    property string label: ""
    property int maxDropdownHeight: 240
    property string _searchText: ""

    readonly property bool opened: dropPopup.opened
    readonly property string _overlayId: "combo_popup_" + String(root)
    readonly property var filteredItems: {
        var q = _searchText.trim().toLowerCase()
        var out = []
        if (!items) return out
        for (var i = 0; i < items.length; ++i) {
            var it = items[i]
            var lbl = typeof it === "string" ? it : (it.label || "")
            var val = (typeof it === "object" && it.value !== undefined) ? it.value : lbl
            if (q.length === 0 || lbl.toLowerCase().indexOf(q) >= 0) {
                out.push({ sourceIndex: i, label: lbl, value: val })
            }
        }
        return out
    }
    readonly property string currentLabel: {
        if (currentIndex >= 0 && items && currentIndex < items.length) {
            var it = items[currentIndex]
            return typeof it === "string" ? it : (it.label || "")
        }
        return ""
    }

    signal activated(int index, var value)
    signal selectionChanged(var values)

    spacing: 4

    Component.onDestruction: TqOverlayManager.unregisterOverlay(_overlayId)

    function itemValueAt(i) {
        var it = items[i]
        return (typeof it === "object" && it.value !== undefined) ? it.value : (typeof it === "string" ? it : (it.label || ""))
    }

    function itemLabelForValue(val) {
        if (!items) return String(val)
        for (var i = 0; i < items.length; ++i) {
            if (itemValueAt(i) === val) {
                var it = items[i]
                return typeof it === "string" ? it : (it.label || String(val))
            }
        }
        return String(val)
    }

    function isValueSelected(val) {
        if (!selectedValues) return false
        return selectedValues.indexOf(val) >= 0
    }

    function toggleValue(val) {
        var next = selectedValues ? selectedValues.slice() : []
        var idx = next.indexOf(val)
        if (idx >= 0) next.splice(idx, 1)
        else next.push(val)
        selectedValues = next
        selectionChanged(next)
    }

    function openPopup() {
        _searchText = ""
        searchBox.text = ""
        dropPopup.open()
    }

    function closePopup() {
        dropPopup.close()
    }

    Text {
        visible: root.label.length > 0
        text: root.label
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(12)
        font.weight: Font.Medium
        color: TqTheme.textMuted
    }

    T.AbstractButton {
        id: trigger
        Layout.fillWidth: true
        implicitWidth: 220
        implicitHeight: Math.max(TqUiProfile.touchMinHeight, contentRow.implicitHeight + 10)
        hoverEnabled: TqUiProfile.hasHover

        Accessible.role: Accessible.ComboBox
        Accessible.name: root.label.length > 0 ? root.label : root.placeholderText

        Keys.onPressed: TqOverlayManager.markKeyboardNav()
        onPressed: TqOverlayManager.markPointerNav()
        onClicked: {
            if (dropPopup.opened) dropPopup.close()
            else root.openPopup()
        }

        background: Rectangle {
            radius: TqTheme.radiusMd
            color: {
                if (!root.enabled) return TqTheme.surfaceAlt
                if (dropPopup.opened) return TqTheme.surface
                if (trigger.down) return TqTheme.surfacePressed
                if (trigger.hovered && TqUiProfile.hasHover) return TqTheme.surfaceHover
                return TqTheme.surfaceAlt
            }
            border.width: dropPopup.opened ? 2 : 1
            border.color: dropPopup.opened ? TqTheme.accent : TqTheme.outline

            Behavior on border.color { ColorAnimation { duration: TqMotion.fast } }
            Behavior on color { ColorAnimation { duration: TqMotion.fast } }

            TqFocusRing {
                target: trigger
            }
        }

        contentItem: RowLayout {
            id: contentRow
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 6

            Item {
                Layout.fillWidth: true
                implicitHeight: root.multiSelect && root.selectedValues && root.selectedValues.length > 0
                                ? chipFlow.implicitHeight
                                : singleTxt.implicitHeight

                Flow {
                    id: chipFlow
                    visible: root.multiSelect && root.selectedValues && root.selectedValues.length > 0
                    width: parent.width
                    spacing: 4

                    Repeater {
                        model: root.selectedValues
                        delegate: Rectangle {
                            id: chip
                            required property var modelData
                            radius: TqTheme.radiusPill
                            color: TqTheme.accentSoft
                            implicitWidth: chipRow.implicitWidth + 12
                            implicitHeight: 24

                            RowLayout {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    text: root.itemLabelForValue(chip.modelData)
                                    font.family: TqTheme.fontFamily
                                    font.pixelSize: TqTheme.sp(12)
                                    font.weight: Font.Medium
                                    color: TqTheme.accent
                                }

                                T.AbstractButton {
                                    implicitWidth: 16
                                    implicitHeight: 16
                                    onClicked: root.toggleValue(chip.modelData)
                                    background: Item {}
                                    contentItem: Item {
                                        TqIcon {
                                            anchors.centerIn: parent
                                            name: "close"
                                            size: 11
                                            color: TqTheme.accent
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    id: singleTxt
                    visible: !(root.multiSelect && root.selectedValues && root.selectedValues.length > 0)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    text: (!root.multiSelect && root.currentLabel.length > 0) ? root.currentLabel : root.placeholderText
                    font.family: TqTheme.fontFamily
                    font.pixelSize: TqTheme.sp(13)
                    color: (!root.multiSelect && root.currentLabel.length > 0) ? TqTheme.textPrimary : TqTheme.textMuted
                    elide: Text.ElideRight
                }
            }

            TqIcon {
                name: "chevron-down"
                size: TqTheme.sp(15)
                color: TqTheme.textMuted
                rotation: dropPopup.opened ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }
            }
        }
    }

    T.Popup {
        id: dropPopup
        parent: trigger
        x: 0
        y: trigger.height + 4
        width: Math.max(200, trigger.width)
        height: Math.min(root.maxDropdownHeight, popCol.implicitHeight + 14)
        padding: 7
        modal: false
        focus: true
        closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutsideParent

        onOpenedChanged: {
            if (opened) {
                var prev = root.Window.window ? root.Window.activeFocusItem : null
                dropPopup.z = TqOverlayManager.registerOverlay(root._overlayId, dropPopup.contentItem, function() {
                    dropPopup.close()
                }, 650, prev)
                if (root.searchable) {
                    searchBox.forceActiveFocus()
                }
            } else {
                TqOverlayManager.unregisterOverlay(root._overlayId)
            }
        }

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: TqMotion.fast; easing.type: Easing.OutCubic }
            NumberAnimation { property: "y"; from: trigger.height - 2; to: trigger.height + 4; duration: TqMotion.normal; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: TqMotion.fast; easing.type: Easing.OutCubic }
        }

        background: Rectangle {
            radius: TqTheme.radiusMd
            color: TqTheme.surface
            border.width: 1
            border.color: TqTheme.outline

            TqElevation {
                level: "md"
            }
        }

        contentItem: ColumnLayout {
            id: popCol
            spacing: 6

            TqSearchBar {
                id: searchBox
                visible: root.searchable
                Layout.fillWidth: true
                implicitHeight: Math.max(34, TqUiProfile.touchMinHeight - 4)
                placeholderText: root.searchPlaceholder
                onTextEdited: function(t) { root._searchText = t }
            }

            ListView {
                id: optionList
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: Math.min(180, contentHeight)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.filteredItems
                ScrollBar.vertical: TqScrollBar {}

                delegate: T.AbstractButton {
                    id: optBtn
                    required property var modelData
                    readonly property bool isChosen: root.multiSelect
                                                   ? root.isValueSelected(modelData.value)
                                                   : (root.currentIndex === modelData.sourceIndex)

                    hoverEnabled: TqUiProfile.hasHover
                    width: optionList.width
                    implicitHeight: Math.max(34, TqUiProfile.touchMinHeight - 2)

                    onPressed: optRipple.trigger(pressX, pressY)
                    onReleased: optRipple.release()
                    onCanceled: optRipple.release()
                    onClicked: {
                        if (root.multiSelect) {
                            root.toggleValue(modelData.value)
                        } else {
                            root.currentIndex = modelData.sourceIndex
                            dropPopup.close()
                            root.activated(modelData.sourceIndex, modelData.value)
                        }
                    }

                    background: Rectangle {
                        radius: TqTheme.radiusSm
                        color: optBtn.isChosen
                               ? TqTheme.accentSoft
                               : (optBtn.down
                                  ? TqTheme.surfacePressed
                                  : ((optBtn.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent"))
                        Behavior on color { ColorAnimation { duration: TqMotion.fast } }

                        TqRipple {
                            id: optRipple
                            anchors.fill: parent
                        }
                    }

                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: optBtn.modelData.label
                            font.family: TqTheme.fontFamily
                            font.pixelSize: TqTheme.sp(13)
                            font.weight: optBtn.isChosen ? Font.DemiBold : Font.Normal
                            color: optBtn.isChosen ? TqTheme.accent : TqTheme.textPrimary
                            elide: Text.ElideRight
                        }

                        TqIcon {
                            visible: optBtn.isChosen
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
