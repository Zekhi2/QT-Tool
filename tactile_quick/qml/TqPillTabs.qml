import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

Rectangle {
    id: root

    property var items: []
    property int currentIndex: 0
    signal tabActivated(int index)

    radius: TqTheme.radiusMd
    color: TqTheme.surfaceAlt
    border.width: 1
    border.color: TqTheme.outline
    implicitHeight: TqUiProfile.touchMinHeight + 4
    implicitWidth: row.implicitWidth + 8

    Item {
        id: trackArea
        anchors.fill: parent
        anchors.margins: 3

        Rectangle {
            id: activePill
            readonly property Item targetItem: (root.currentIndex >= 0 && root.currentIndex < tabRepeater.count)
                                               ? tabRepeater.itemAt(root.currentIndex)
                                               : null
            visible: targetItem !== null
            x: targetItem ? targetItem.x : 0
            y: 0
            width: targetItem ? targetItem.width : 0
            height: trackArea.height
            radius: TqTheme.radiusSm + 1
            color: TqTheme.accent

            Behavior on x {
                NumberAnimation { duration: TqTheme.animNormal; easing.type: Easing.OutCubic }
            }
            Behavior on width {
                NumberAnimation { duration: TqTheme.animNormal; easing.type: Easing.OutCubic }
            }
        }

        RowLayout {
            id: row
            anchors.fill: parent
            spacing: 4

            Repeater {
                id: tabRepeater
                model: root.items
                delegate: T.AbstractButton {
                    id: tabBtn
                    required property int index
                    required property var modelData
                    readonly property bool selected: root.currentIndex === index

                    hoverEnabled: TqUiProfile.hasHover
                    Layout.fillHeight: true
                    implicitWidth: Math.max(64, lbl.implicitWidth + 24)
                    onClicked: {
                        root.currentIndex = index
                        root.tabActivated(index)
                    }

                    background: Rectangle {
                        radius: TqTheme.radiusSm + 1
                        color: tabBtn.selected
                               ? "transparent"
                               : (tabBtn.down
                                  ? TqTheme.surfacePressed
                                  : ((tabBtn.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent"))
                        Behavior on color { ColorAnimation { duration: TqTheme.animFast } }
                    }

                    contentItem: Text {
                        id: lbl
                        text: typeof tabBtn.modelData === "string" ? tabBtn.modelData : (tabBtn.modelData.label || "")
                        font.family: TqTheme.fontFamily
                        font.pixelSize: TqTheme.sp(13)
                        font.weight: tabBtn.selected ? Font.DemiBold : Font.Normal
                        color: tabBtn.selected ? TqTheme.accentText : TqTheme.textPrimary
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}
