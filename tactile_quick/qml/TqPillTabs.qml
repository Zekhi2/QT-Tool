import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

Rectangle {
    id: root

    // Array of string OR { label: string, value?: any, tone?: "accent"|"ok"|"warn"|"danger" }
    property var items: []
    property int currentIndex: 0
    signal tabActivated(int index)

    function pillColorFor(item) {
        if (!item || typeof item !== "object") return TqTheme.accent
        if (item.tone === "danger") return TqTheme.danger
        if (item.tone === "warn") return TqTheme.warn
        if (item.tone === "ok") return TqTheme.ok
        return TqTheme.accent
    }

    radius: TqTheme.radiusMd
    color: TqTheme.surfaceAlt
    border.width: 1
    border.color: TqTheme.outline
    implicitHeight: TqUiProfile.touchMinHeight + 4
    implicitWidth: row.implicitWidth + 6

    Item {
        id: trackArea
        anchors.fill: parent
        anchors.margins: 3

        Rectangle {
            id: activePill
            readonly property Item targetItem: (root.currentIndex >= 0 && root.currentIndex < tabRepeater.count)
                                               ? tabRepeater.itemAt(root.currentIndex)
                                               : null
            readonly property var targetData: (root.items && root.currentIndex >= 0 && root.currentIndex < root.items.length)
                                              ? root.items[root.currentIndex]
                                              : null
            visible: targetItem !== null
            x: targetItem ? targetItem.x : 0
            y: 0
            width: targetItem ? targetItem.width : 0
            height: trackArea.height
            radius: TqTheme.radiusSm + 1
            color: root.pillColorFor(targetData)

            Behavior on x {
                NumberAnimation { duration: TqTheme.animNormal; easing.type: Easing.OutCubic }
            }
            Behavior on width {
                NumberAnimation { duration: TqTheme.animNormal; easing.type: Easing.OutCubic }
            }
            Behavior on color {
                ColorAnimation { duration: TqTheme.animFast }
            }
        }

        RowLayout {
            id: row
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            spacing: 4

            Repeater {
                id: tabRepeater
                model: root.items
                delegate: T.AbstractButton {
                    id: tabBtn
                    required property int index
                    required property var modelData
                    readonly property bool selected: root.currentIndex === index
                    readonly property string tabLabel: typeof modelData === "string" ? modelData : (modelData.label || "")

                    hoverEnabled: TqUiProfile.hasHover
                    Layout.fillHeight: true
                    implicitWidth: Math.max(58, Math.ceil(metricLbl.implicitWidth) + 22)
                    onClicked: {
                        root.currentIndex = index
                        root.tabActivated(index)
                    }

                    Text {
                        id: metricLbl
                        visible: false
                        text: tabBtn.tabLabel
                        font.family: TqTheme.fontFamily
                        font.pixelSize: TqTheme.sp(13)
                        font.weight: Font.DemiBold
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
                        text: tabBtn.tabLabel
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
