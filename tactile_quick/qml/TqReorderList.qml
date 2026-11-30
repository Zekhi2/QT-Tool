import QtQuick
import QtQuick.Layouts

Item {
    id: root

    // Array of { id?: any, title: string, subtitle?: string, badge?: string }
    property var items: []
    property int rowHeight: Math.max(50, TqUiProfile.touchMinHeight + 10)
    property int rowSpacing: 8

    property int _dragFromIdx: -1
    property int _dragHoverIdx: -1

    signal reordered(int fromIndex, int toIndex, var updatedItems)

    implicitWidth: 320
    implicitHeight: items && items.length > 0
                    ? items.length * rowHeight + (items.length - 1) * rowSpacing
                    : 0

    function visualIndexFor(sourceIndex) {
        if (_dragFromIdx < 0 || _dragHoverIdx < 0 || _dragFromIdx === _dragHoverIdx) {
            return sourceIndex
        }
        if (sourceIndex === _dragFromIdx) {
            return _dragHoverIdx
        }
        if (_dragFromIdx < _dragHoverIdx && sourceIndex > _dragFromIdx && sourceIndex <= _dragHoverIdx) {
            return sourceIndex - 1
        }
        if (_dragFromIdx > _dragHoverIdx && sourceIndex >= _dragHoverIdx && sourceIndex < _dragFromIdx) {
            return sourceIndex + 1
        }
        return sourceIndex
    }

    function commitOrder(fromIdx, toIdx) {
        if (fromIdx === toIdx || fromIdx < 0 || toIdx < 0 || !items) return
        var copy = items.slice()
        var moved = copy.splice(fromIdx, 1)[0]
        copy.splice(toIdx, 0, moved)
        items = copy
        reordered(fromIdx, toIdx, copy)
    }

    Repeater {
        model: root.items
        delegate: Rectangle {
            id: card
            required property int index
            required property var modelData
            readonly property bool beingDragged: root._dragFromIdx === index
            readonly property int targetVisualIdx: root.visualIndexFor(index)
            readonly property real restingY: targetVisualIdx * (root.rowHeight + root.rowSpacing)

            width: root.width
            height: root.rowHeight
            y: restingY
            z: beingDragged ? 10 : 1
            radius: TqTheme.radiusMd
            color: beingDragged ? TqTheme.surface : TqTheme.surfaceAlt
            border.width: beingDragged ? 2 : 1
            border.color: beingDragged ? TqTheme.accent : TqTheme.outline
            scale: beingDragged ? 1.015 : 1.0

            Behavior on y {
                enabled: !card.beingDragged
                NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
            }
            Behavior on scale {
                NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 12
                spacing: 10

                Item {
                    id: handleArea
                    implicitWidth: 32
                    Layout.fillHeight: true

                    Text {
                        anchors.centerIn: parent
                        text: "≡"
                        font.family: TqTheme.monoFontFamily
                        font.pixelSize: 16
                        color: card.beingDragged ? TqTheme.accent : TqTheme.textMuted
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.SizeVerCursor
                        drag.target: card
                        drag.axis: Drag.YAxis
                        drag.minimumY: 0
                        drag.maximumY: Math.max(0, root.height - card.height)

                        onPressed: {
                            root._dragFromIdx = card.index
                            root._dragHoverIdx = card.index
                        }
                        onPositionChanged: {
                            if (!card.beingDragged) return
                            var step = root.rowHeight + root.rowSpacing
                            var midY = card.y + card.height * 0.5
                            var nextIdx = Math.floor(midY / step)
                            nextIdx = Math.max(0, Math.min(root.items.length - 1, nextIdx))
                            if (nextIdx !== root._dragHoverIdx) {
                                root._dragHoverIdx = nextIdx
                            }
                        }
                        onReleased: {
                            var fromI = root._dragFromIdx
                            var toI = root._dragHoverIdx
                            root._dragFromIdx = -1
                            root._dragHoverIdx = -1
                            if (fromI !== toI && fromI >= 0 && toI >= 0) {
                                root.commitOrder(fromI, toI)
                            } else {
                                card.y = Qt.binding(function() { return card.restingY })
                            }
                        }
                        onCanceled: {
                            root._dragFromIdx = -1
                            root._dragHoverIdx = -1
                            card.y = Qt.binding(function() { return card.restingY })
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: card.modelData.title || ""
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: TqTheme.textPrimary
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: !!(card.modelData.subtitle && card.modelData.subtitle.length > 0)
                        Layout.fillWidth: true
                        text: card.modelData.subtitle || ""
                        font.family: TqTheme.monoFontFamily
                        font.pixelSize: 12
                        color: TqTheme.textMuted
                        elide: Text.ElideRight
                    }
                }

                TqBadge {
                    visible: !!(card.modelData.badge && card.modelData.badge.length > 0)
                    text: card.modelData.badge || ""
                    tone: "accent"
                    implicitHeight: 20
                }
            }
        }
    }
}
