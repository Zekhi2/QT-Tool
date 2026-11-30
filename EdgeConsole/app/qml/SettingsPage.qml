import QtQuick
import QtQuick.Layouts
import TactileQuick

TqScrollArea {
    id: page

    property var layerStack: null
    property bool configHydrated: false
    padding: 14

    function isValidIpv4(ip) {
        var m = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/.exec(ip.trim())
        if (!m) return false
        for (var i = 1; i <= 4; ++i) {
            var n = parseInt(m[i], 10)
            if (n < 0 || n > 255) return false
        }
        return true
    }

    function hydrateConfigFromDaemon() {
        var cfg = edgeController.config
        if (!cfg || !cfg.eth0Ip) return
        ipField.text = cfg.eth0Ip
        maskField.text = cfg.eth0Mask
        gwField.text = cfg.eth0Gateway
        canField.text = String(cfg.can0Bitrate)
        uartField.text = String(cfg.uart1Baud)
        pollField.text = String(cfg.pollIntervalMs)
        ipField.errorText = ""
        maskField.errorText = ""
        gwField.errorText = ""
        configHydrated = true
    }

    Connections {
        target: edgeController
        function onSnapshotChanged() {
            if (!page.configHydrated) {
                page.hydrateConfigFromDaemon()
            }
        }
    }

    Component.onCompleted: hydrateConfigFromDaemon()

    // Network & Bus parameters
    TqCard {
        width: parent.width
        implicitHeight: cfgCol.implicitHeight + 28

        ColumnLayout {
            id: cfgCol
            anchors.fill: parent
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "设备参数下发 (L4 → L3)"
                    font.family: TqTheme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: TqTheme.textPrimary
                }
                Item { Layout.fillWidth: true }
                TqButton {
                    text: "同步当前"
                    compact: true
                    variant: "ghost"
                    enabled: edgeController.connected
                    onClicked: page.hydrateConfigFromDaemon()
                }
                TqButton {
                    text: "应用配置"
                    variant: "primary"
                    enabled: edgeController.connected
                    onClicked: {
                        var bad = false
                        ipField.errorText = page.isValidIpv4(ipField.text) ? "" : "IPv4 格式错误"
                        if (ipField.errorText.length > 0) { ipField.shake(); bad = true }
                        maskField.errorText = page.isValidIpv4(maskField.text) ? "" : "掩码格式错误"
                        if (maskField.errorText.length > 0) { maskField.shake(); bad = true }
                        gwField.errorText = page.isValidIpv4(gwField.text) ? "" : "网关格式错误"
                        if (gwField.errorText.length > 0) { gwField.shake(); bad = true }
                        if (bad) return

                        edgeController.updateConfig(
                            ipField.text,
                            maskField.text,
                            gwField.text,
                            parseInt(canField.text) || 0,
                            parseInt(uartField.text) || 0,
                            parseInt(pollField.text) || 500
                        )
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: page.width >= 760 ? 3 : 2
                columnSpacing: 10
                rowSpacing: 10

                TqInputField { id: ipField; Layout.fillWidth: true; label: "eth0 IP"; text: "192.168.10.50"; monospace: true }
                TqInputField { id: maskField; Layout.fillWidth: true; label: "子网掩码"; text: "255.255.255.0"; monospace: true }
                TqInputField { id: gwField; Layout.fillWidth: true; label: "默认网关"; text: "192.168.10.1"; monospace: true }
                TqInputField { id: canField; Layout.fillWidth: true; label: "CAN0 波特率"; text: "500000"; monospace: true }
                TqInputField { id: uartField; Layout.fillWidth: true; label: "UART1 波特率"; text: "115200"; monospace: true }
                TqInputField { id: pollField; Layout.fillWidth: true; label: "采集周期 (ms)"; text: "500"; monospace: true }
            }
        }
    }

    // Systemd / L3 services
    TqCard {
        width: parent.width
        implicitHeight: svcCol.implicitHeight + 28

        ColumnLayout {
            id: svcCol
            anchors.fill: parent
            spacing: 8

            Text {
                text: "后台服务"
                font.family: TqTheme.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: TqTheme.textPrimary
            }

            Repeater {
                model: edgeController.services
                delegate: Rectangle {
                    required property var modelData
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
                            text: modelData.name
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: TqTheme.textPrimary
                            Layout.fillWidth: true
                        }

                        Text {
                            text: modelData.running ? ("PID " + modelData.pid) : "--"
                            font.family: TqTheme.monoFontFamily
                            font.pixelSize: 12
                            color: TqTheme.textMuted
                        }

                        TqBadge {
                            text: modelData.running ? "RUNNING" : "STOPPED"
                            tone: modelData.running ? "ok" : "neutral"
                        }

                        TqToggle {
                            enabled: edgeController.connected
                            checked: modelData.running
                            onToggled: edgeController.toggleService(modelData.name, checked)
                        }
                    }
                }
            }
        }
    }

    // Diagnostics & dangerous actions
    TqCard {
        width: parent.width
        implicitHeight: diagCol.implicitHeight + 28

        ColumnLayout {
            id: diagCol
            anchors.fill: parent
            spacing: 10

            Text {
                text: "联调与维护"
                font.family: TqTheme.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: TqTheme.textPrimary
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                TqButton {
                    text: "高温告警注入"
                    variant: "tonal"
                    enabled: edgeController.connected
                    onClicked: edgeController.injectFault("thermal")
                }

                TqButton {
                    text: "CAN0 故障注入"
                    variant: "tonal"
                    enabled: edgeController.connected
                    onClicked: edgeController.injectFault("can_err")
                }

                TqToggle {
                    checked: TqMotion.reduceAnimations
                    text: "精简动效"
                    onToggled: TqMotion.reduceAnimations = checked
                }

                Item { Layout.fillWidth: true }

                TqCheckBox {
                    id: confirmRebootChk
                    checked: true
                    text: "二次确认"
                }

                TqButton {
                    text: "软重启设备"
                    variant: "danger"
                    enabled: edgeController.connected
                    onClicked: {
                        if (confirmRebootChk.checked && page.layerStack) {
                            page.layerStack.openConfirm(
                                "确认软重启设备",
                                "指令将通过本地 IPC 下发至 L3 守护进程执行。",
                                "执行重启",
                                true,
                                function() { edgeController.rebootDevice() }
                            )
                        } else {
                            edgeController.rebootDevice()
                        }
                    }
                }
            }
        }
    }
}
