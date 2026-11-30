import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Templates as T

Rectangle {
    id: table

    // Array of { key: string, title: string, widthWeight?: real, width?: int, align?: int, mono?: bool }
    property var columns: []
    property var rows: []
    property int selectedRow: -1
    property bool sortable: true
    property string sortKey: ""
    property bool sortAsc: true

    signal rowClicked(int index, var rowData)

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

        // Fixed sortable header
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 36
            color: TqTheme.surfaceAlt

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                Repeater {
                    model: table.columns
                    delegate: T.AbstractButton {
                        id: hdrBtn
                        required property var modelData
                        readonly property bool isSorted: table.sortable && table.sortKey === modelData.key

                        hoverEnabled: TqUiProfile.hasHover && table.sortable
                        Layout.fillHeight: true
                        Layout.fillWidth: !modelData.width
                        Layout.preferredWidth: modelData.width || 0
                        Layout.preferredHeight: 36

                        onClicked: {
                            if (!table.sortable) return
                            if (table.sortKey === modelData.key) {
                                table.sortAsc = !table.sortAsc
                            } else {
                                table.sortKey = modelData.key
                                table.sortAsc = true
                            }
                        }

                        background: Rectangle {
                            color: (hdrBtn.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent"
                        }

                        contentItem: RowLayout {
                            spacing: 4
                            Text {
                                Layout.fillWidth: true
                                text: hdrBtn.modelData.title || ""
                                font.family: TqTheme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: hdrBtn.isSorted ? TqTheme.accent : TqTheme.textMuted
                                horizontalAlignment: hdrBtn.modelData.align || Text.AlignLeft
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: hdrBtn.isSorted
                                text: table.sortAsc ? "▲" : "▼"
                                font.pixelSize: 9
                                color: TqTheme.accent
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
            model: table.displayRows
            ScrollBar.vertical: TqScrollBar {}

            delegate: T.AbstractButton {
                id: rowBtn
                required property int index
                required property var modelData
                readonly property bool isSelected: table.selectedRow === index

                hoverEnabled: TqUiProfile.hasHover
                width: rowList.width
                height: Math.max(38, TqUiProfile.touchMinHeight)

                onPressed: rowRipple.trigger(pressX, pressY)
                onReleased: rowRipple.release()
                onCanceled: rowRipple.release()
                onClicked: {
                    table.selectedRow = index
                    table.rowClicked(index, modelData)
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

                    Repeater {
                        model: table.columns
                        delegate: Text {
                            required property var modelData
                            readonly property var cellVal: rowBtn.modelData ? rowBtn.modelData[modelData.key] : ""
                            Layout.fillWidth: !modelData.width
                            Layout.preferredWidth: modelData.width || 0
                            text: cellVal !== undefined ? String(cellVal) : ""
                            font.family: modelData.mono ? TqTheme.monoFontFamily : TqTheme.fontFamily
                            font.pixelSize: 13
                            color: rowBtn.isSelected ? TqTheme.textPrimary : TqTheme.textPrimary
                            horizontalAlignment: modelData.align || Text.AlignLeft
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
