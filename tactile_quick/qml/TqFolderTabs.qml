import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

Item {
    id: root

    // Array of string OR { label: string, value?: any, count?: int, muted?: bool }
    property var items: []
    property int currentIndex: 0
    signal tabActivated(int index, var value)

    implicitHeight: Math.max(40, TqUiProfile.touchMinHeight + 2)
    implicitWidth: row.implicitWidth

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: TqTheme.divider
    }

    Item {
        id: trackArea
        anchors.fill: parent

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
                    readonly property int tabCount: (typeof modelData === "object" && modelData.count !== undefined) ? modelData.count : -1
                    readonly property bool tabMuted: (typeof modelData === "object" && !!modelData.muted)

                    hoverEnabled: TqUiProfile.hasHover
                    Layout.fillHeight: true
                    implicitWidth: Math.max(58, Math.ceil(metricTxt.implicitWidth + (tabCount > 0 ? badgeBox.implicitWidth + 6 : 0)) + 24)

                    onPressed: tabRipple.trigger(pressX, pressY)
                    onReleased: tabRipple.release()
                    onCanceled: tabRipple.release()
                    onClicked: {
                        root.currentIndex = index
                        var val = (typeof modelData === "object" && modelData.value !== undefined) ? modelData.value : tabLabel
                        root.tabActivated(index, val)
                    }

                    Text {
                        id: metricTxt
                        visible: false
                        text: tabBtn.tabLabel
                        font.family: TqTheme.fontFamily
                        font.pixelSize: TqTheme.sp(13)
                        font.weight: Font.DemiBold
                    }

                    background: Rectangle {
                        radius: TqTheme.radiusSm
                        color: tabBtn.down
                               ? TqTheme.surfacePressed
                               : ((tabBtn.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent")
                        Behavior on color { ColorAnimation { duration: TqMotion.fast } }

                        TqRipple {
                            id: tabRipple
                            anchors.fill: parent
                        }
                    }

                    contentItem: Item {
                        Row {
                            id: contentRow
                            anchors.centerIn: parent
                            spacing: 6

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tabBtn.tabLabel
                                font.family: TqTheme.fontFamily
                                font.pixelSize: TqTheme.sp(13)
                                font.weight: tabBtn.selected ? Font.DemiBold : Font.Medium
                                color: tabBtn.selected ? TqTheme.accent : TqTheme.textMuted
                                Behavior on color { ColorAnimation { duration: TqMotion.fast } }
                            }

                            Rectangle {
                                id: badgeBox
                                anchors.verticalCenter: parent.verticalCenter
                                visible: tabBtn.tabCount > 0
                                radius: TqTheme.radiusPill
                                implicitHeight: 18
                                implicitWidth: Math.max(20, countTxt.implicitWidth + 10)
                                color: tabBtn.selected
                                       ? TqTheme.accent
                                       : (tabBtn.tabMuted ? TqTheme.badgeMutedBg : TqTheme.accent)

                                Text {
                                    id: countTxt
                                    anchors.centerIn: parent
                                    text: tabBtn.tabCount > 99 ? "99+" : String(tabBtn.tabCount)
                                    font.family: TqTheme.fontFamily
                                    font.pixelSize: TqTheme.sp(11)
                                    font.weight: Font.DemiBold
                                    color: TqTheme.accentText
                                }
                            }
                        }
                    }
                }
            }
        }

        // Animated Telegram bottom folder indicator
        Rectangle {
            id: activeBar
            readonly property Item targetItem: (root.currentIndex >= 0 && root.currentIndex < tabRepeater.count)
                                               ? tabRepeater.itemAt(root.currentIndex)
                                               : null
            visible: targetItem !== null
            x: targetItem ? (targetItem.x + 10) : 0
            y: trackArea.height - 3
            width: targetItem ? Math.max(20, targetItem.width - 20) : 0
            height: 3
            radius: 1.5
            color: TqTheme.accent

            Behavior on x {
                NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
            }
            Behavior on width {
                NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
            }
        }
    }
}
