import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Templates as T

Rectangle {
    id: table

    // Array of { key: string, title: string, widthWeight?: real, width?: int, align?: int, mono?: bool }
    property var columns: []
    property var rows: []
    property var model: null
    property int selectedRow: -1
    property bool multiSelect: false
    property var selectedRows: []
    // Array of { id: string, label: string, tone?: "primary"|"tonal"|"danger"|"ghost" }
    property var batchActions: []
    property bool sortable: true
    property string sortKey: ""
    property bool sortAsc: true
    property string highlightText: ""
    property var _colWidths: ({})

    signal rowClicked(int index, var rowData)
    signal sortRequested(string key, bool asc)
    signal batchActionTriggered(string actionId, var selectedIndices)

    readonly property bool hasSelectionBar: multiSelect && selectedRows && selectedRows.length > 0

    readonly property var displayRows: {
        if (!rows) return []
        var copy = rows.slice()
        if (sortable && sortKey.length > 0) {
            var k = sortKey
            var dir = sortAsc ? 1 : -1
            copy.sort(function(a, b) {
                var va = a[k]
                var vb = b[k]
                if (typeof va === "number" && typeof vb === "number") {
                    return (va - vb) * dir
                }
                var sa = va !== undefined ? String(va) : ""
                var sb = vb !== undefined ? String(vb) : ""
                return sa.localeCompare(sb) * dir
            })
        }
        return copy
    }

    function effectiveColumnWidth(col) {
        if (col && _colWidths[col.key] !== undefined) {
            return _colWidths[col.key]
        }
        return (col && col.width) ? col.width : 0
    }

    function setColumnWidth(key, w) {
        var next = Object.assign({}, _colWidths)
        next[key] = Math.max(56, Math.round(w))
        _colWidths = next
    }

    function isRowMultiSelected(idx) {
        return selectedRows && selectedRows.indexOf(idx) >= 0
    }

    function toggleMultiRow(idx) {
        var next = selectedRows ? selectedRows.slice() : []
        var pos = next.indexOf(idx)
        if (pos >= 0) next.splice(pos, 1)
        else next.push(idx)
        next.sort(function(a, b) { return a - b })
        selectedRows = next
    }

    function clearSelection() {
        selectedRows = []
    }

    function escapeHtml(str) {
        return String(str)
            .replace(/&/g, "&amp;")
            .replace(/</g, "&lt;")
            .replace(/>/g, "&gt;")
    }

    function formatCellText(rawVal) {
        var str = rawVal !== undefined && rawVal !== null ? String(rawVal) : ""
        var q = highlightText ? highlightText.trim() : ""
        if (q.length === 0) return escapeHtml(str)
        var lower = str.toLowerCase()
        var qLower = q.toLowerCase()
        var pos = lower.indexOf(qLower)
        if (pos < 0) return escapeHtml(str)

        var out = ""
        var cursor = 0
        while (pos >= 0) {
            out += escapeHtml(str.slice(cursor, pos))
            out += "<font color=\"" + TqTheme.accent + "\"><b>"
                + escapeHtml(str.slice(pos, pos + q.length))
                + "</b></font>"
            cursor = pos + q.length
            pos = lower.indexOf(qLower, cursor)
        }
        out += escapeHtml(str.slice(cursor))
        return out
    }

    radius: TqTheme.radiusMd
    color: TqTheme.surface
    border.width: 1
    border.color: TqTheme.outline
    implicitWidth: 420
    implicitHeight: 220
    clip: true

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Fixed sortable header (or batch selection bar overlay)
        Rectangle {
            id: headerBox
            Layout.fillWidth: true
            implicitHeight: 38
            color: TqTheme.surfaceAlt
            clip: true

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8
                opacity: table.hasSelectionBar ? 0.0 : 1.0
                enabled: !table.hasSelectionBar
                Behavior on opacity { NumberAnimation { duration: TqMotion.fast } }

                Item {
                    visible: table.multiSelect
                    implicitWidth: 26
                    Layout.fillHeight: true

                    TqCheckBox {
                        anchors.centerIn: parent
                        checked: {
                            var count = table.model !== null ? rowList.count : table.displayRows.length
                            return count > 0 && table.selectedRows && table.selectedRows.length === count
                        }
                        onToggled: {
                            var count = table.model !== null ? rowList.count : table.displayRows.length
                            if (checked) {
                                var all = []
                                for (var i = 0; i < count; ++i) all.push(i)
                                table.selectedRows = all
                            } else {
                                table.clearSelection()
                            }
                        }
                    }
                }

                Repeater {
                    model: table.columns
                    delegate: Item {
                        id: hdrSlot
                        required property var modelData
                        readonly property int customW: table.effectiveColumnWidth(modelData)
                        readonly property bool isSorted: table.sortable && table.sortKey === modelData.key

                        Layout.fillHeight: true
                        Layout.fillWidth: customW <= 0
                        Layout.preferredWidth: customW > 0 ? customW : 0

                        T.AbstractButton {
                            id: hdrBtn
                            anchors.fill: parent
                            anchors.rightMargin: 4
                            hoverEnabled: TqUiProfile.hasHover && table.sortable

                            onClicked: {
                                if (!table.sortable) return
                                if (table.sortKey === hdrSlot.modelData.key) {
                                    table.sortAsc = !table.sortAsc
                                } else {
                                    table.sortKey = hdrSlot.modelData.key
                                    table.sortAsc = true
                                }
                                table.sortRequested(table.sortKey, table.sortAsc)
                            }

                            background: Rectangle {
                                color: (hdrBtn.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent"
                            }

                            contentItem: RowLayout {
                                spacing: 4
                                Text {
                                    Layout.fillWidth: true
                                    text: hdrSlot.modelData.title || ""
                                    font.family: TqTheme.fontFamily
                                    font.pixelSize: TqTheme.sp(12)
                                    font.weight: Font.DemiBold
                                    color: hdrSlot.isSorted ? TqTheme.accent : TqTheme.textMuted
                                    horizontalAlignment: hdrSlot.modelData.align || Text.AlignLeft
                                    elide: Text.ElideRight
                                }
                                TqIcon {
                                    visible: hdrSlot.isSorted
                                    name: table.sortAsc ? "sort-asc" : "sort-desc"
                                    size: TqTheme.sp(13)
                                    color: TqTheme.accent
                                }
                            }
                        }

                        // Column resize handle
                        MouseArea {
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.right: parent.right
                            width: 6
                            cursorShape: Qt.SplitHCursor
                            property real startX: 0
                            property real startW: 0
                            onPressed: function(mouse) {
                                startX = mapToItem(headerBox, mouse.x, 0).x
                                startW = hdrSlot.width
                            }
                            onPositionChanged: function(mouse) {
                                var curX = mapToItem(headerBox, mouse.x, 0).x
                                table.setColumnWidth(hdrSlot.modelData.key, startW + (curX - startX))
                            }
                        }
                    }
                }
            }

            // Telegram Web Selection Action Bar
            Rectangle {
                anchors.fill: parent
                color: TqTheme.accentSoft
                opacity: table.hasSelectionBar ? 1.0 : 0.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    TqIconButton {
                        iconName: "close"
                        variant: "ghost"
                        implicitWidth: 28
                        implicitHeight: 28
                        onClicked: table.clearSelection()
                    }

                    Text {
                        text: "已选 " + String(table.selectedRows ? table.selectedRows.length : 0) + " 项"
                        font.family: TqTheme.fontFamily
                        font.pixelSize: TqTheme.sp(12)
                        font.weight: Font.DemiBold
                        color: TqTheme.accent
                    }

                    Item { Layout.fillWidth: true }

                    Repeater {
                        model: table.batchActions
                        delegate: TqButton {
                            required property var modelData
                            text: modelData.label || ""
                            variant: modelData.tone || "tonal"
                            compact: true
                            onClicked: {
                                var aid = modelData.id || modelData.label || ""
                                table.batchActionTriggered(aid, table.selectedRows ? table.selectedRows.slice() : [])
                            }
                        }
                    }
                }
            }

            TqDivider {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
            }
        }

        ListView {
            id: rowList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: table.model !== null ? table.model : table.displayRows
            ScrollBar.vertical: TqScrollBar {}

            delegate: T.AbstractButton {
                id: rowBtn
                readonly property bool isSelected: table.multiSelect
                                                 ? table.isRowMultiSelected(index)
                                                 : (table.selectedRow === index)

                function cellValue(colKey) {
                    if (table.model !== null) {
                        var v = model[colKey]
                        return v !== undefined ? v : ""
                    }
                    var rowObj = (typeof modelData !== "undefined" && modelData) ? modelData : model
                    var val = rowObj ? rowObj[colKey] : undefined
                    return val !== undefined ? val : ""
                }

                function currentRowSnapshot() {
                    if (table.model === null) {
                        return (typeof modelData !== "undefined" && modelData) ? modelData : model
                    }
                    var snap = {}
                    for (var i = 0; i < table.columns.length; ++i) {
                        var k = table.columns[i].key
                        snap[k] = model[k]
                    }
                    return snap
                }

                hoverEnabled: TqUiProfile.hasHover
                width: rowList.width
                height: Math.max(38, TqUiProfile.touchMinHeight)

                onPressed: rowRipple.trigger(pressX, pressY)
                onReleased: rowRipple.release()
                onCanceled: rowRipple.release()
                onClicked: {
                    if (table.multiSelect) {
                        table.toggleMultiRow(index)
                    } else {
                        table.selectedRow = index
                    }
                    table.rowClicked(index, rowBtn.currentRowSnapshot())
                }

                background: Rectangle {
                    color: rowBtn.isSelected
                           ? TqTheme.accentSoft
                           : (rowBtn.down
                              ? TqTheme.surfacePressed
                              : ((rowBtn.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent"))
                    Behavior on color { ColorAnimation { duration: TqMotion.fast } }

                    TqRipple {
                        id: rowRipple
                        anchors.fill: parent
                    }

                    TqDivider {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                    }
                }

                contentItem: RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Item {
                        visible: table.multiSelect
                        implicitWidth: 26
                        Layout.fillHeight: true

                        TqCheckBox {
                            anchors.centerIn: parent
                            checked: rowBtn.isSelected
                            onToggled: table.toggleMultiRow(index)
                        }
                    }

                    Repeater {
                        model: table.columns
                        delegate: Text {
                            required property var modelData
                            readonly property int customW: table.effectiveColumnWidth(modelData)
                            readonly property var rawVal: rowBtn.cellValue(modelData.key)

                            Layout.fillWidth: customW <= 0
                            Layout.preferredWidth: customW > 0 ? customW : 0
                            textFormat: table.highlightText && table.highlightText.length > 0 ? Text.StyledText : Text.PlainText
                            text: table.highlightText && table.highlightText.length > 0
                                  ? table.formatCellText(rawVal)
                                  : (rawVal !== undefined && rawVal !== null ? String(rawVal) : "")
                            font.family: modelData.mono ? TqTheme.monoFontFamily : TqTheme.fontFamily
                            font.pixelSize: TqTheme.sp(13)
                            color: TqTheme.textPrimary
                            horizontalAlignment: modelData.align || Text.AlignLeft
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
