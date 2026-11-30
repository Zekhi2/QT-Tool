import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import TactileQuick

ColumnLayout {
    id: page

    property bool showDoPanel: true
    readonly property var channelTabs: ["ALL", "can0", "can1", "uart1"]

    spacing: 12

    // Channel stats strip
    GridLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 14
        Layout.rightMargin: 14
        Layout.topMargin: 14
        columns: 3
        columnSpacing: 10

        Repeater {
            model: edgeController.busChannels
            delegate: TqCard {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 82

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: modelData.id + " · " + modelData.protocol
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: TqTheme.textPrimary
                        }
                        Item { Layout.fillWidth: true }
                        TqBadge {
                            text: modelData.online ? "ONLINE" : "OFF"
                            tone: modelData.errCount > 0 ? "warn" : (modelData.online ? "ok" : "neutral")
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Text {
                            text: "RX " + modelData.rxCount
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: TqTheme.textMuted
                        }
                        Text {
                            text: "TX " + modelData.txCount
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: TqTheme.textMuted
                        }
                        Text {
                            text: "ERR " + modelData.errCount
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: modelData.errCount > 0 ? TqTheme.danger : TqTheme.textMuted
                        }
                    }
                }
            }
        }
    }

    // Collapsible DO control panel
    TqCard {
        Layout.fillWidth: true
        Layout.leftMargin: 14
        Layout.rightMargin: 14
        implicitHeight: doWrapCol.implicitHeight + 28

        ColumnLayout {
            id: doWrapCol
            anchors.fill: parent
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "DO 输出控制"
                    font.family: TqTheme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: TqTheme.textPrimary
                }
                Item { Layout.fillWidth: true }
                TqButton {
                    text: page.showDoPanel ? "收起" : "展开"
                    compact: true
                    variant: "ghost"
                    onClicked: page.showDoPanel = !page.showDoPanel
                }
            }

            TqSlideCollapse {
                Layout.fillWidth: true
                expanded: page.showDoPanel

                ColumnLayout {
                    width: parent.width
                    spacing: 10

                    GridLayout {
                        Layout.fillWidth: true
                        columns: page.width >= 760 ? 4 : 2
                        columnSpacing: 10
                        rowSpacing: 8

                        Repeater {
                            model: edgeController.doChannels
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: Math.max(46, TqUiProfile.touchMinHeight + 6)
                                radius: TqTheme.radiusMd
                                color: TqTheme.surfaceAlt

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            text: modelData.id
                                            font.family: TqTheme.monoFontFamily
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                            color: TqTheme.textPrimary
                                        }
                                        Text {
                                            text: modelData.name
                                            font.family: TqTheme.fontFamily
                                            font.pixelSize: 12
                                            color: TqTheme.textMuted
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }

                                    TqToggle {
                                        enabled: edgeController.connected
                                        checked: modelData.state
                                        onToggled: edgeController.toggleDo(modelData.id, checked)
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Math.max(44, TqUiProfile.touchMinHeight + 4)
                        radius: TqTheme.radiusMd
                        color: TqTheme.surfaceAlt

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 12

                            Text {
                                text: "PWM0 风扇"
                                font.family: TqTheme.fontFamily
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: TqTheme.textPrimary
                            }

                            TqSlider {
                                id: pwmSlider
                                Layout.fillWidth: true
                                from: 0
                                to: 100
                                stepSize: 5
                                enabled: edgeController.connected
                                value: edgeController.fanPwmPercent
                                onPressedChanged: {
                                    if (!pressed && edgeController.connected) {
                                        edgeController.setFanPwm(Math.round(value))
                                    }
                                }
                            }

                            Text {
                                text: Math.round(pwmSlider.value) + "%"
                                font.family: TqTheme.monoFontFamily
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: TqTheme.accent
                                Layout.preferredWidth: 44
                                horizontalAlignment: Text.AlignRight
                            }
                        }
                    }
                }
            }
        }
    }

    // Live frame stream card
    TqCard {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.leftMargin: 14
        Layout.rightMargin: 14
        Layout.bottomMargin: 14

        ColumnLayout {
            anchors.fill: parent
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                TqFolderTabs {
                    items: page.channelTabs
                    currentIndex: Math.max(0, page.channelTabs.indexOf(edgeController.busChannelFilter))
                    onTabActivated: function(idx) {
                        edgeController.busChannelFilter = page.channelTabs[idx]
                    }
                }

                TqTextField {
                    id: txPayloadInput
                    Layout.fillWidth: true
                    text: "AA 55 01 02 03 04 05 06"
                    placeholderText: "HEX 负载"
                }

                TqButton {
                    text: "发送测试帧"
                    variant: "primary"
                    enabled: edgeController.connected
                    onClicked: {
                        var ch = edgeController.busChannelFilter === "ALL" ? "can0" : edgeController.busChannelFilter
                        edgeController.sendTestFrame(ch, txPayloadInput.text)
                    }
                }

                TqButton {
                    text: edgeController.busPaused ? "继续" : "暂停"
                    variant: "tonal"
                    onClicked: edgeController.busPaused = !edgeController.busPaused
                }

                TqButton {
                    text: "清空"
                    variant: "ghost"
                    onClicked: edgeController.clearBusFrames()
                }
            }

            ListView {
                id: frameList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 4
                model: edgeController.busFrameModel
                ScrollBar.vertical: TqScrollBar {}

                delegate: Rectangle {
                    required property string timeText
                    required property string channelId
                    required property string direction
                    required property string frameId
                    required property string payloadHex
                    required property int dlc

                    width: frameList.width
                    height: 36
                    radius: TqTheme.radiusSm
                    color: TqTheme.surfaceAlt

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Text {
                            text: timeText
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: TqTheme.textMuted
                            Layout.preferredWidth: 86
                        }

                        TqBadge {
                            text: channelId
                            tone: "accent"
                            implicitHeight: 20
                        }

                        TqBadge {
                            text: direction
                            tone: direction === "TX" ? "ok" : "neutral"
                            implicitHeight: 20
                            implicitWidth: 40
                        }

                        Text {
                            text: frameId
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: TqTheme.textPrimary
                            Layout.preferredWidth: 68
                        }

                        Text {
                            Layout.fillWidth: true
                            text: payloadHex
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: TqTheme.textPrimary
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "[" + dlc + "]"
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: TqTheme.textMuted
                        }
                    }
                }
            }
        }
    }
}
