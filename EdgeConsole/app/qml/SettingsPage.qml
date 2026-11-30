import QtQuick
import QtQuick.Layouts
import TactileQuick

TqScrollArea {
    id: page

    property var layerStack: null
    property var menuHost: null
    property bool configHydrated: false
    readonly property var canBitrateOptions: ["50000", "125000", "250000", "500000", "1000000"]
    readonly property var uartBaudOptions: ["9600", "38400", "115200", "460800", "921600"]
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

    function indexForOption(list, val) {
        var idx = list.indexOf(String(val))
        return idx >= 0 ? idx : 0
    }

    function hydrateConfigFromDaemon() {
        var cfg = edgeController.config
        if (!cfg || !cfg.eth0Ip) return
        ipField.text = cfg.eth0Ip
        maskField.text = cfg.eth0Mask
        gwField.text = cfg.eth0Gateway
        canDrop.currentIndex = indexForOption(canBitrateOptions, cfg.can0Bitrate)
        uartDrop.currentIndex = indexForOption(uartBaudOptions, cfg.uart1Baud)
        pollInput.value = cfg.pollIntervalMs || 500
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

    Component {
        id: keypadComp
        TqKeypad {}
    }

    // Network & Bus parameters
    TqCard {
        width: parent.width
        implicitHeight: cfgCol.implicitHeight + 28

        ColumnLayout {
            id: cfgCol
            anchors.fill: parent
            spacing: 10

            TqSectionHeader {
                title: "设备参数下发 (L4 → L3)"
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
                            parseInt(canDrop.currentValue, 10) || 500000,
                            parseInt(uartDrop.currentValue, 10) || 115200,
                            Math.round(pollInput.value) || 500
                        )
                    }
                }
            }

            TqDivider {}

            GridLayout {
                Layout.fillWidth: true
                columns: page.width >= 760 ? 3 : 2
                columnSpacing: 10
                rowSpacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    TqInputField {
                        id: ipField
                        Layout.fillWidth: true
                        label: "eth0 IP"
                        text: "192.168.10.50"
                        monospace: true
                    }
                    TqIconButton {
                        glyph: "⌨"
                        variant: "tonal"
                        Layout.alignment: Qt.AlignBottom
                        onClicked: {
                            if (page.layerStack) {
                                page.layerStack.push("编辑 eth0 IP", keypadComp, {
                                    initialValue: ipField.text,
                                    allowDot: true,
                                    onDone: function(v) {
                                        ipField.text = v
                                        ipField.errorText = ""
                                    }
                                }, 340)
                            }
                        }
                    }
                }

                TqInputField { id: maskField; Layout.fillWidth: true; label: "子网掩码"; text: "255.255.255.0"; monospace: true }
                TqInputField { id: gwField; Layout.fillWidth: true; label: "默认网关"; text: "192.168.10.1"; monospace: true }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text { text: "CAN0 波特率"; font.family: TqTheme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; color: TqTheme.textMuted }
                    TqDropdown {
                        id: canDrop
                        Layout.fillWidth: true
                        menuHost: page.menuHost
                        items: page.canBitrateOptions
                        currentIndex: 3
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text { text: "UART1 波特率"; font.family: TqTheme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; color: TqTheme.textMuted }
                    TqDropdown {
                        id: uartDrop
                        Layout.fillWidth: true
                        menuHost: page.menuHost
                        items: page.uartBaudOptions
                        currentIndex: 2
                    }
                }

                TqNumberInput {
                    id: pollInput
                    Layout.fillWidth: true
                    label: "采集周期"
                    value: 500
                    minValue: 200
                    maxValue: 5000
                    step: 100
                    unit: "ms"
                }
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

            TqSectionHeader { title: "后台服务" }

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

            TqSectionHeader { title: "联调与维护" }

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
