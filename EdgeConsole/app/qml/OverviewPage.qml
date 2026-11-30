import QtQuick
import QtQuick.Layouts
import TactileQuick

TqScrollArea {
    id: page

    property var quickMenu: null
    padding: 14

    // Top KPI row
    GridLayout {
        width: parent.width
        columns: page.width >= 760 ? 4 : 2
        columnSpacing: 10
        rowSpacing: 10

        // CPU
        TqCard {
            Layout.fillWidth: true
            implicitHeight: 94
            RowLayout {
                anchors.fill: parent
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "CPU"
                            font.family: TqTheme.fontFamily
                            font.pixelSize: 13
                            color: TqTheme.textMuted
                        }
                        Item { Layout.fillWidth: true }
                        TqBadge {
                            text: edgeController.cpuPercent >= 80 ? "高负载" : "正常"
                            tone: edgeController.cpuPercent >= 80 ? "warn" : "ok"
                        }
                    }
                    TqAnimatedNumber {
                        value: edgeController.cpuPercent
                        decimals: 1
                        suffix: "%"
                        font.pixelSize: 24
                    }
                }
                TqRadialProgress {
                    implicitWidth: 36
                    implicitHeight: 36
                    value: edgeController.cpuPercent / 100.0
                    activeColor: edgeController.cpuPercent >= 80 ? TqTheme.warn : TqTheme.accent
                }
            }
        }

        // Memory
        TqCard {
            Layout.fillWidth: true
            implicitHeight: 94
            RowLayout {
                anchors.fill: parent
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "内存"
                            font.family: TqTheme.fontFamily
                            font.pixelSize: 13
                            color: TqTheme.textMuted
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: edgeController.memTotalMb > 0
                                  ? Math.round(edgeController.memUsedMb * 100 / edgeController.memTotalMb) + "%"
                                  : "0%"
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: TqTheme.accent
                        }
                    }
                    Text {
                        text: edgeController.memUsedMb + " / " + edgeController.memTotalMb + " MB"
                        font.family: TqTheme.monoFontFamily
                        font.pixelSize: 18
                        font.weight: Font.Bold
                        color: TqTheme.textPrimary
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    TqProgressBar {
                        Layout.fillWidth: true
                        implicitHeight: 4
                        value: edgeController.memTotalMb > 0
                               ? (edgeController.memUsedMb / edgeController.memTotalMb)
                               : 0.0
                    }
                }
                TqRadialProgress {
                    implicitWidth: 36
                    implicitHeight: 36
                    value: edgeController.memTotalMb > 0
                           ? (edgeController.memUsedMb / edgeController.memTotalMb)
                           : 0.0
                    activeColor: TqTheme.accent
                }
            }
        }

        // Temperature
        TqCard {
            Layout.fillWidth: true
            implicitHeight: 94
            ColumnLayout {
                anchors.fill: parent
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "SoC 温度"
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 13
                        color: TqTheme.textMuted
                    }
                    Item { Layout.fillWidth: true }
                    TqBadge {
                        text: edgeController.tempCelsius >= 75 ? "过温" : "正常"
                        tone: edgeController.tempCelsius >= 75 ? "danger" : "ok"
                    }
                }
                TqAnimatedNumber {
                    value: edgeController.tempCelsius
                    decimals: 1
                    suffix: " °C"
                    font.pixelSize: 24
                    color: edgeController.tempCelsius >= 75 ? TqTheme.danger : TqTheme.textPrimary
                }
            }
        }

        // E907 Real-time Core
        TqCard {
            Layout.fillWidth: true
            implicitHeight: 94
            ColumnLayout {
                anchors.fill: parent
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "E907 实时核"
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 13
                        color: TqTheme.textMuted
                    }
                    Item { Layout.fillWidth: true }
                    TqBadge {
                        text: edgeController.e907Alive ? "RUN" : "STOP"
                        tone: edgeController.e907Alive ? "ok" : "danger"
                    }
                }
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    TqAnimatedNumber {
                        visible: edgeController.e907Alive
                        anchors.verticalCenter: parent.verticalCenter
                        value: edgeController.e907JitterUs
                        decimals: 1
                        suffix: " μs"
                        font.pixelSize: 22
                    }
                    Text {
                        visible: !edgeController.e907Alive
                        anchors.verticalCenter: parent.verticalCenter
                        text: "--"
                        font.family: TqTheme.monoFontFamily
                        font.pixelSize: 22
                        font.weight: Font.Bold
                        color: TqTheme.textMuted
                    }
                }
            }
        }
    }

    // Trend charts row
    GridLayout {
        width: parent.width
        columns: page.width >= 760 ? 2 : 1
        columnSpacing: 12
        rowSpacing: 12

        TqCard {
            Layout.fillWidth: true
            implicitHeight: 192

            ColumnLayout {
                anchors.fill: parent
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "CPU 负载趋势 (%)"
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: TqTheme.textPrimary
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: edgeController.uptimeText
                        font.family: TqTheme.monoFontFamily
                        font.pixelSize: 12
                        color: TqTheme.textMuted
                    }
                    TqButton {
                        id: pollRateBtn
                        compact: true
                        variant: "tonal"
                        enabled: edgeController.connected
                        text: (edgeController.config.pollIntervalMs || 500) + "ms ▾"
                        onClicked: {
                            if (page.quickMenu) {
                                var pt = pollRateBtn.mapToItem(page.quickMenu, 0, pollRateBtn.height + 4)
                                page.quickMenu.openAt(pt.x, pt.y)
                            }
                        }
                    }
                }

                TqSparkline {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    values: edgeController.cpuHistory
                    minValue: 0
                    maxValue: 100
                    strokeColor: TqTheme.accent
                    fillColor: TqTheme.accentSoft
                }
            }
        }

        TqCard {
            Layout.fillWidth: true
            implicitHeight: 192

            ColumnLayout {
                anchors.fill: parent
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "SoC 温度趋势 (°C)"
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: TqTheme.textPrimary
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: edgeController.platformTag
                        font.family: TqTheme.monoFontFamily
                        font.pixelSize: 12
                        color: TqTheme.textMuted
                    }
                }

                TqSparkline {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    values: edgeController.tempHistory
                    minValue: 20
                    maxValue: 95
                    strokeColor: edgeController.tempCelsius >= 75 ? TqTheme.danger : TqTheme.ok
                    fillColor: edgeController.tempCelsius >= 75 ? TqTheme.dangerSoft : TqTheme.okSoft
                }
            }
        }
    }

    // Network interfaces (3x GMAC)
    TqCard {
        width: parent.width
        implicitHeight: netCol.implicitHeight + 28

        ColumnLayout {
            id: netCol
            anchors.fill: parent
            spacing: 10

            Text {
                text: "网络接口 (GMAC)"
                font.family: TqTheme.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: TqTheme.textPrimary
            }

            Repeater {
                model: edgeController.netInterfaces
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 42
                    radius: TqTheme.radiusMd
                    color: TqTheme.surfaceAlt

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        Text {
                            text: modelData.name
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: TqTheme.textPrimary
                            Layout.preferredWidth: 56
                        }

                        TqBadge {
                            text: modelData.linkUp ? "UP" : "DOWN"
                            tone: modelData.linkUp ? "ok" : "neutral"
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.ip
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 13
                            color: TqTheme.textMuted
                        }

                        Text {
                            text: "RX " + Number(modelData.rxKbps).toFixed(1) + " KB/s"
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: TqTheme.accent
                        }

                        Text {
                            text: "TX " + Number(modelData.txKbps).toFixed(1) + " KB/s"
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
