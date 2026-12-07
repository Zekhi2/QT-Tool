import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import TactileQuick

ColumnLayout {
    id: page

    readonly property var levelTabs: ["ALL", "INFO", "WARN", "ERROR"]
    readonly property var levelTabItems: [
        { label: "ALL", value: "ALL", tone: "accent" },
        { label: "INFO", value: "INFO", tone: "accent" },
        { label: "WARN", value: "WARN", tone: "warn" },
        { label: "ERROR", value: "ERROR", tone: "danger" }
    ]
    spacing: 12

    // Alarms card (visible when alarms exist)
    TqCard {
        visible: edgeController.alarms.length > 0
        Layout.fillWidth: true
        Layout.leftMargin: 14
        Layout.rightMargin: 14
        Layout.topMargin: 14
        implicitHeight: alarmCol.implicitHeight + 28

        ColumnLayout {
            id: alarmCol
            anchors.fill: parent
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "活动告警 (" + edgeController.alarms.length + ")"
                    font.family: TqTheme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: TqTheme.textPrimary
                }
                Item { Layout.fillWidth: true }
                TqButton {
                    text: "全部确认"
                    compact: true
                    variant: "tonal"
                    enabled: edgeController.connected && edgeController.unackedAlarmCount > 0
                    onClicked: edgeController.ackAlarm("")
                }
            }

            Repeater {
                model: edgeController.alarms
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: Math.max(40, TqUiProfile.touchMinHeight)
                    radius: TqTheme.radiusMd
                    color: modelData.acked ? TqTheme.surfaceAlt : (modelData.severity === "ERROR" ? TqTheme.dangerSoft : TqTheme.warnSoft)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        TqBadge {
                            text: modelData.severity
                            tone: modelData.severity === "ERROR" ? "danger" : "warn"
                        }

                        Text {
                            text: modelData.timeText
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: TqTheme.textMuted
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.message
                            font.family: TqTheme.fontFamily
                            font.pixelSize: 13
                            color: TqTheme.textPrimary
                            elide: Text.ElideRight
                        }

                        TqButton {
                            text: modelData.acked ? "已确认" : "确认"
                            compact: true
                            variant: modelData.acked ? "ghost" : "primary"
                            enabled: edgeController.connected && !modelData.acked
                            onClicked: edgeController.ackAlarm(modelData.id)
                        }
                    }
                }
            }
        }
    }

    // Virtualized log stream
    TqCard {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.leftMargin: 14
        Layout.rightMargin: 14
        Layout.topMargin: edgeController.alarms.length > 0 ? 0 : 14
        Layout.bottomMargin: 14

        ColumnLayout {
            anchors.fill: parent
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                TqPillTabs {
                    items: page.levelTabItems
                    currentIndex: Math.max(0, page.levelTabs.indexOf(edgeController.logLevelFilter))
                    onTabActivated: function(idx) {
                        edgeController.logLevelFilter = page.levelTabs[idx]
                    }
                }

                TqSearchBar {
                    Layout.fillWidth: true
                    placeholderText: "筛选模块或内容..."
                    text: edgeController.logKeyword
                    onTextEdited: function(t) { edgeController.logKeyword = t }
                }

                TqButton {
                    text: edgeController.logPaused ? "继续" : "暂停"
                    variant: "tonal"
                    onClicked: edgeController.logPaused = !edgeController.logPaused
                }

                TqButton {
                    text: "导出"
                    variant: "tonal"
                    onClicked: edgeController.exportLogs()
                }

                TqButton {
                    text: "清空"
                    variant: "ghost"
                    onClicked: edgeController.clearLogs()
                }
            }

            TqStreamListView {
                id: logList
                Layout.fillWidth: true
                Layout.fillHeight: true
                stickEdge: "top"
                spacing: 4
                model: edgeController.logModel
                floatingSectionText: edgeController.logLevelFilter + " · " + logList.count + " 条"

                delegate: Rectangle {
                    required property string timeText
                    required property string level
                    required property string source
                    required property string message

                    width: logList.listView.width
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
                            text: level
                            tone: level === "ERROR" ? "danger" : (level === "WARN" ? "warn" : "neutral")
                            implicitHeight: 20
                            implicitWidth: 56
                        }

                        Text {
                            text: source
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: TqTheme.accent
                            Layout.preferredWidth: 74
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: message
                            font.family: TqTheme.fontFamily
                            font.pixelSize: 13
                            color: TqTheme.textPrimary
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }
}
