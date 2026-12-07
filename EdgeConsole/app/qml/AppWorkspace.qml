import QtQuick
import QtQuick.Layouts
import TactileQuick

Item {
    id: workspace

    property int currentPage: 0

    Connections {
        target: edgeController
        function onToastRequested(message, tone) {
            toastHost.show(message, tone)
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Left navigation rail
        Rectangle {
            Layout.preferredWidth: TqUiProfile.embedded ? 176 : 192
            Layout.fillHeight: true
            color: TqTheme.surface

            Rectangle {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: 1
                color: TqTheme.divider
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 4
                    spacing: 6

                    TqIconButton {
                        id: menuBtn
                        glyph: "☰"
                        variant: "ghost"
                        onClicked: {
                            var pt = menuBtn.mapToItem(mainMenu, 0, menuBtn.height + 4)
                            mainMenu.openAt(pt.x, pt.y)
                        }
                    }

                    Rectangle {
                        width: 9
                        height: 9
                        radius: 4.5
                        color: edgeController.connected ? TqTheme.ok : TqTheme.danger
                    }

                    Text {
                        Layout.fillWidth: true
                        text: edgeController.connectionStateText
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: edgeController.connected ? TqTheme.textPrimary : TqTheme.danger
                        elide: Text.ElideRight
                    }
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    glyph: "◈"
                    text: "概览"
                    active: workspace.currentPage === 0
                    onClicked: workspace.currentPage = 0
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    glyph: "⇄"
                    text: "总线与 I/O"
                    active: workspace.currentPage === 1
                    onClicked: workspace.currentPage = 1
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    glyph: "≡"
                    text: "日志与告警"
                    active: workspace.currentPage === 2
                    badgeCount: edgeController.unackedAlarmCount
                    badgeTone: "danger"
                    onClicked: workspace.currentPage = 2
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    glyph: "⚙"
                    text: "系统配置"
                    active: workspace.currentPage === 3
                    onClicked: workspace.currentPage = 3
                }

                Item { Layout.fillHeight: true }

                TqButton {
                    visible: TqUiProfile.embedded
                    Layout.fillWidth: true
                    text: TqTheme.darkMode ? "☀ 浅色" : "☾ 深色"
                    variant: "tonal"
                    onClicked: TqTheme.darkMode = !TqTheme.darkMode
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    text: (edgeController.hostName || "T153-Node") + " · " + (TqUiProfile.softwareRenderer ? "SW" : "RHI")
                    font.family: TqTheme.monoFontFamily
                    font.pixelSize: 12
                    color: TqTheme.textMuted
                    elide: Text.ElideRight
                }
            }
        }

        // Main content column
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // L3 Disconnected banner
            Rectangle {
                visible: !edgeController.connected
                Layout.fillWidth: true
                implicitHeight: 40
                color: TqTheme.dangerSoft

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 10

                    TqRadialProgress {
                        indeterminate: true
                        implicitWidth: 18
                        implicitHeight: 18
                        strokeWidth: 2.5
                        activeColor: TqTheme.danger
                        trackColor: TqTheme.surfaceAlt
                    }

                    TqBadge {
                        text: "OFFLINE"
                        tone: "danger"
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "IPC (" + edgeController.socketName + ") 未连接，等待 edge_daemon 响应..."
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 13
                        color: TqTheme.danger
                        elide: Text.ElideRight
                    }
                }
            }

            // Active unacked alarm strip
            Rectangle {
                visible: edgeController.connected && edgeController.unackedAlarmCount > 0 && workspace.currentPage !== 2
                Layout.fillWidth: true
                implicitHeight: 38
                color: TqTheme.warnSoft

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 12
                    spacing: 10

                    TqBadge {
                        text: "告警 " + edgeController.unackedAlarmCount
                        tone: "warn"
                    }

                    Text {
                        Layout.fillWidth: true
                        text: edgeController.alarms.length > 0 ? edgeController.alarms[0].message : ""
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 13
                        color: TqTheme.warn
                        elide: Text.ElideRight
                    }

                    TqButton {
                        text: "查看"
                        compact: true
                        variant: "tonal"
                        onClicked: workspace.currentPage = 2
                    }
                }
            }

            TqPageTransition {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: workspace.currentPage
                onInteractiveBackTriggered: function(idx) { workspace.currentPage = idx }

                OverviewPage {
                    quickMenu: pollQuickMenu
                }
                BusPage {}
                LogsPage {}
                SettingsPage {
                    layerStack: layerStack
                    menuHost: settingsMenu
                }
            }
        }
    }

    TqPopupMenu {
        id: settingsMenu
        anchors.fill: parent
    }

    TqPopupMenu {
        id: pollQuickMenu
        anchors.fill: parent
        menuWidth: 150
        readonly property int currentPoll: edgeController.config.pollIntervalMs || 500
        items: [
            { label: "200 ms", value: 200, checked: currentPoll === 200 },
            { label: "500 ms", value: 500, checked: currentPoll === 500 },
            { label: "1000 ms", value: 1000, checked: currentPoll === 1000 },
            { label: "2000 ms", value: 2000, checked: currentPoll === 2000 }
        ]
        onItemTriggered: function(val) {
            edgeController.setPollInterval(val)
        }
    }

    TqPopupMenu {
        id: mainMenu
        anchors.fill: parent
        menuWidth: 215
        subMenuWidth: 195
        footerText: "EdgeConsole · " + (TqUiProfile.softwareRenderer ? "SW" : "RHI")
        items: [
            { label: "深色模式", icon: TqTheme.darkMode ? "☀" : "☾", toggle: true, checked: TqTheme.darkMode, value: "toggle_dark" },
            { label: "精简动效", icon: "⚡", toggle: true, checked: TqMotion.reduceAnimations, value: "toggle_motion" },
            { type: "separator" },
            {
                label: "更多",
                icon: "⋮",
                submenu: [
                    { label: "节点详情", icon: "◈", value: "node_detail" },
                    { label: "切换强调色", icon: "◐", value: "cycle_accent" },
                    { label: "注入高温告警", icon: "⚠", value: "fault_thermal" },
                    { label: "注入 CAN0 故障", icon: "⇄", value: "fault_can" }
                ]
            }
        ]
        onItemTriggered: function(val) {
            if (val === "toggle_dark") {
                TqTheme.darkMode = !TqTheme.darkMode
            } else if (val === "toggle_motion") {
                TqMotion.reduceAnimations = !TqMotion.reduceAnimations
            } else if (val === "cycle_accent") {
                var order = ["default", "teal", "amber", "blue", "purple"]
                var next = order[(order.indexOf(TqTheme.accentPreset) + 1) % order.length]
                TqTheme.accentPreset = next
                toastHost.show("强调色: " + next, "accent")
            } else if (val === "fault_thermal") {
                edgeController.injectFault("thermal")
            } else if (val === "fault_can") {
                edgeController.injectFault("can_err")
            } else if (val === "node_detail") {
                layerStack.push("节点与 IPC 状态", nodeDetailComp, {}, 460)
            }
        }
    }

    Component {
        id: nodeDetailComp
        ColumnLayout {
            property var layerHost: null
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: infoGrid.implicitHeight + 20
                radius: TqTheme.radiusMd
                color: TqTheme.surfaceAlt

                GridLayout {
                    id: infoGrid
                    anchors.fill: parent
                    anchors.margins: 10
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 8

                    Text { text: "主机"; font.family: TqTheme.fontFamily; font.pixelSize: 13; color: TqTheme.textMuted }
                    Text { text: edgeController.hostName || "--"; font.family: TqTheme.monoFontFamily; font.pixelSize: 13; color: TqTheme.textPrimary }

                    Text { text: "平台"; font.family: TqTheme.fontFamily; font.pixelSize: 13; color: TqTheme.textMuted }
                    Text { text: edgeController.platformTag || "--"; font.family: TqTheme.monoFontFamily; font.pixelSize: 13; color: TqTheme.textPrimary }

                    Text { text: "IPC 通道"; font.family: TqTheme.fontFamily; font.pixelSize: 13; color: TqTheme.textMuted }
                    Text { text: edgeController.socketName; font.family: TqTheme.monoFontFamily; font.pixelSize: 13; color: TqTheme.accent }

                    Text { text: "运行时间"; font.family: TqTheme.fontFamily; font.pixelSize: 13; color: TqTheme.textMuted }
                    Text { text: edgeController.uptimeText; font.family: TqTheme.monoFontFamily; font.pixelSize: 13; color: TqTheme.textPrimary }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Item { Layout.fillWidth: true }
                TqButton {
                    text: "软重启..."
                    variant: "danger"
                    enabled: edgeController.connected
                    onClicked: {
                        if (layerHost) {
                            layerHost.openConfirm(
                                "确认软重启设备",
                                "指令将通过本地 IPC 下发至 L3 守护进程执行。",
                                "执行重启",
                                true,
                                function() { edgeController.rebootDevice() }
                            )
                        }
                    }
                }
                TqButton {
                    text: "关闭"
                    variant: "tonal"
                    onClicked: if (layerHost) layerHost.close()
                }
            }
        }
    }

    TqLayerStack {
        id: layerStack
        anchors.fill: parent
    }

    TqToastHost {
        id: toastHost
        anchors.fill: parent
    }
}
