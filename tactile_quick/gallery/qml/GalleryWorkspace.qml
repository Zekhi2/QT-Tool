import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import TactileQuick

Item {
    id: workspace

    property int currentPage: 0
    property int radioChoice: 0
    property bool collapseOpen: true
    property bool fadeShown: true
    property bool stressRunning: false
    property real demoProgress: 0.42
    property var sparkSamples: [22, 34, 28, 45, 51, 39, 64, 58, 72, 61, 48, 53]
    property int _frameTicks: 0
    property int measuredFps: 0
    property var reorderItems: [
        { id: "n1", title: "can0 · 500 kbps", subtitle: "RX 1204 · TX 882", badge: "CAN-FD" },
        { id: "n2", title: "uart1 · 115200", subtitle: "Modbus RTU", badge: "RS485" },
        { id: "n3", title: "e907-rpmsg", subtitle: "14.2 μs", badge: "AMP" },
        { id: "n4", title: "eth0 · 192.168.10.50", subtitle: "1000 Mbps", badge: "GMAC" }
    ]

    // Frame rate probe for software renderer benchmarking
    Item {
        id: fpsProbe
        visible: workspace.currentPage === 4
        RotationAnimator on rotation {
            from: 0; to: 360; duration: 4000; loops: Animation.Infinite
            running: workspace.currentPage === 4 && workspace.stressRunning
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: workspace.currentPage === 4
        onTriggered: {
            workspace.measuredFps = workspace._frameTicks
            workspace._frameTicks = 0
        }
    }

    Connections {
        target: workspace.Window.window
        enabled: workspace.currentPage === 4
        function onFrameSwapped() {
            workspace._frameTicks += 1
        }
    }

    Timer {
        interval: 50
        repeat: true
        running: workspace.stressRunning && workspace.currentPage === 4
        onTriggered: {
            var next = workspace.sparkSamples.slice(1)
            var last = next[next.length - 1]
            var delta = (Math.random() - 0.48) * 18
            next.push(Math.max(8, Math.min(95, last + delta)))
            workspace.sparkSamples = next
            workspace.demoProgress = next[next.length - 1] / 100.0
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // Left navigation rail
        Rectangle {
            Layout.preferredWidth: TqUiProfile.embedded ? 182 : 198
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

                    TqButton {
                        id: menuBtn
                        text: "☰"
                        compact: true
                        variant: "ghost"
                        implicitWidth: 34
                        onClicked: {
                            var pt = menuBtn.mapToItem(galleryMenu, 0, menuBtn.height + 4)
                            galleryMenu.openAt(pt.x, pt.y)
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "TactileQuick"
                        font.family: TqTheme.fontFamily
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: TqTheme.textPrimary
                        elide: Text.ElideRight
                    }
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    glyph: "◉"
                    text: "基础控件"
                    active: workspace.currentPage === 0
                    onClicked: workspace.currentPage = 0
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    glyph: "⇄"
                    text: "导航与菜单"
                    active: workspace.currentPage === 1
                    onClicked: workspace.currentPage = 1
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    glyph: "⌨"
                    text: "表单与输入"
                    active: workspace.currentPage === 2
                    onClicked: workspace.currentPage = 2
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    glyph: "☰"
                    text: "弹层与重排"
                    badgeCount: 2
                    badgeTone: "accent"
                    active: workspace.currentPage === 3
                    onClicked: workspace.currentPage = 3
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    glyph: "◈"
                    text: "仪表与压测"
                    active: workspace.currentPage === 4
                    onClicked: workspace.currentPage = 4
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
                    text: (TqUiProfile.embedded ? "TOUCH" : "DESKTOP") + " · " + (TqUiProfile.softwareRenderer ? "SW" : "RHI")
                    font.family: TqTheme.monoFontFamily
                    font.pixelSize: 12
                    color: TqTheme.textMuted
                }
            }
        }

        // Pages host
        TqPageTransition {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: workspace.currentPage

            // Page 0: Base controls
            TqScrollArea {
                padding: 16

                TqCard {
                    width: parent.width
                    implicitHeight: btnCol.implicitHeight + 28
                    ColumnLayout {
                        id: btnCol
                        anchors.fill: parent
                        spacing: 12
                        TqSectionHeader { title: "按钮与悬浮动作" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            TqButton { text: "Primary"; variant: "primary"; onClicked: toastHost.show("Primary", "accent") }
                            TqButton { text: "Tonal"; variant: "tonal"; onClicked: toastHost.show("Tonal", "neutral") }
                            TqButton { text: "Ghost"; variant: "ghost"; onClicked: toastHost.show("Ghost", "ok") }
                            TqButton { text: "Danger"; variant: "danger"; onClicked: toastHost.show("Danger", "danger") }
                            Item { Layout.fillWidth: true }
                            TqFab { glyph: "+"; onClicked: toastHost.show("FAB 触发", "accent") }
                        }
                    }
                }

                TqCard {
                    width: parent.width
                    implicitHeight: selCol.implicitHeight + 28
                    ColumnLayout {
                        id: selCol
                        anchors.fill: parent
                        spacing: 12
                        TqSectionHeader { title: "选择与状态" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16
                            TqCheckBox { checked: true; text: "启用" }
                            TqRadioButton { checked: workspace.radioChoice === 0; text: "模式 A"; onClicked: workspace.radioChoice = 0 }
                            TqRadioButton { checked: workspace.radioChoice === 1; text: "模式 B"; onClicked: workspace.radioChoice = 1 }
                            TqToggle { checked: TqTheme.darkMode; text: "深色"; onToggled: TqTheme.darkMode = checked }
                        }
                        TqDivider {}
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            TqBadge { text: "OK"; tone: "ok" }
                            TqBadge { text: "WARN"; tone: "warn" }
                            TqBadge { text: "ERROR"; tone: "danger" }
                            TqBadge { text: "ACCENT"; tone: "accent" }
                            TqSlider { Layout.fillWidth: true; from: 0; to: 100; value: 65 }
                        }
                    }
                }

                TqCard {
                    width: parent.width
                    implicitHeight: listCol.implicitHeight + 28
                    ColumnLayout {
                        id: listCol
                        anchors.fill: parent
                        spacing: 4
                        TqSectionHeader { title: "列表行" }
                        TqListItem { Layout.fillWidth: true; avatarGlyph: "C"; title: "can0"; valueText: "500 kbps"; badgeText: "UP"; badgeTone: "ok"; active: true }
                        TqListItem { Layout.fillWidth: true; avatarGlyph: "U"; avatarColor: TqTheme.ok; title: "uart1"; valueText: "115200"; showChevron: true }
                    }
                }
            }

            // Page 1: Nav, Search & Dropdown
            TqScrollArea {
                padding: 16

                TqCard {
                    width: parent.width
                    implicitHeight: navCol.implicitHeight + 28
                    ColumnLayout {
                        id: navCol
                        anchors.fill: parent
                        spacing: 12
                        TqSectionHeader { title: "分组标签与胶囊切换" }
                        TqFolderTabs {
                            Layout.fillWidth: true
                            items: [
                                { label: "All", count: 12 },
                                { label: "CAN-FD", count: 4, muted: true },
                                { label: "告警", count: 2 }
                            ]
                        }
                        TqPillTabs { items: ["实时", "历史", "统计"] }
                    }
                }

                TqCard {
                    width: parent.width
                    implicitHeight: srchCol.implicitHeight + 28
                    ColumnLayout {
                        id: srchCol
                        anchors.fill: parent
                        spacing: 12
                        TqSectionHeader { title: "搜索、下拉与提示" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            TqSearchBar { Layout.fillWidth: true; placeholderText: "搜索..." }
                            TqDropdown {
                                menuHost: sharedMenu
                                items: ["500000", "250000", "125000", "1000000"]
                                currentIndex: 0
                                onActivated: function(idx, val) { toastHost.show("选择: " + val, "accent") }
                            }
                            TqButton {
                                id: tipBtn
                                text: "悬停提示"
                                variant: "tonal"
                                TqTooltip {
                                    x: 0
                                    y: parent.height + 6
                                    text: "桌面模式可见，触控模式自动禁用"
                                    targetHovered: tipBtn.hovered
                                }
                            }
                        }
                    }
                }
            }

            // Page 2: Forms, TimeInput & Keypad
            TqScrollArea {
                padding: 16

                TqCard {
                    width: parent.width
                    implicitHeight: formCol.implicitHeight + 28
                    ColumnLayout {
                        id: formCol
                        anchors.fill: parent
                        spacing: 12
                        TqSectionHeader { title: "输入校验与触控键盘" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            TqInputField {
                                id: sampleInput
                                Layout.fillWidth: true
                                label: "IPv4 地址"
                                text: "192.168.10.50"
                                monospace: true
                            }
                            TqButton {
                                text: "触发错误抖动"
                                variant: "danger"
                                onClicked: {
                                    sampleInput.errorText = "格式无效"
                                    sampleInput.shake()
                                }
                            }
                            TqButton {
                                text: "触控键盘"
                                variant: "primary"
                                onClicked: {
                                    layerStack.push("触控数字键盘", keypadComp, {
                                        initialValue: sampleInput.text,
                                        onDone: function(val) {
                                            sampleInput.text = val
                                            sampleInput.errorText = ""
                                        }
                                    }, 340)
                                }
                            }
                        }
                        TqDivider {}
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            Text { text: "定时周期"; font.family: TqTheme.fontFamily; font.pixelSize: 13; color: TqTheme.textPrimary }
                            TqTimeInput {}
                        }
                    }
                }
            }

            // Page 3: Layers, Transitions & Reorder
            TqScrollArea {
                padding: 16

                TqCard {
                    width: parent.width
                    implicitHeight: layerCol.implicitHeight + 28
                    ColumnLayout {
                        id: layerCol
                        anchors.fill: parent
                        spacing: 10
                        TqSectionHeader { title: "弹层栈与折叠过渡" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            TqButton {
                                text: "打开多层弹层"
                                variant: "primary"
                                onClicked: layerStack.push("第一层详情", layerOneComp, {}, 440)
                            }
                            TqButton {
                                text: "带动作 Toast"
                                variant: "tonal"
                                onClicked: toastHost.show("配置已更新", "ok", 3500, "撤销", "undo_demo")
                            }
                            TqButton {
                                text: workspace.collapseOpen ? "收起面板" : "展开面板"
                                variant: "ghost"
                                onClicked: workspace.collapseOpen = !workspace.collapseOpen
                            }
                            TqButton {
                                text: workspace.fadeShown ? "淡出块" : "淡入块"
                                variant: "ghost"
                                onClicked: workspace.fadeShown = !workspace.fadeShown
                            }
                        }
                        TqSlideCollapse {
                            width: parent.width
                            expanded: workspace.collapseOpen
                            Rectangle {
                                width: parent.width
                                height: 42
                                radius: TqTheme.radiusMd
                                color: TqTheme.surfaceAlt
                                Text {
                                    anchors.centerIn: parent
                                    text: "TqSlideCollapse"
                                    font.family: TqTheme.monoFontFamily
                                    font.pixelSize: 13
                                    color: TqTheme.textPrimary
                                }
                            }
                        }
                        TqFadeWrap {
                            width: parent.width
                            shown: workspace.fadeShown
                            Rectangle {
                                width: parent.width
                                height: 38
                                radius: TqTheme.radiusMd
                                color: TqTheme.accentSoft
                                Text {
                                    anchors.centerIn: parent
                                    text: "TqFadeWrap"
                                    font.family: TqTheme.monoFontFamily
                                    font.pixelSize: 13
                                    color: TqTheme.accent
                                }
                            }
                        }
                    }
                }

                TqCard {
                    width: parent.width
                    implicitHeight: reCol.implicitHeight + 28
                    ColumnLayout {
                        id: reCol
                        anchors.fill: parent
                        spacing: 10
                        TqSectionHeader { title: "拖拽重排列表" }
                        TqReorderList {
                            Layout.fillWidth: true
                            items: workspace.reorderItems
                            onReordered: function(fromIdx, toIdx, updated) {
                                workspace.reorderItems = updated
                                toastHost.show(fromIdx + " → " + toIdx, "accent")
                            }
                        }
                    }
                }
            }

            // Page 4: Gauges & Software-Renderer Stress Benchmark
            TqScrollArea {
                padding: 16

                TqCard {
                    width: parent.width
                    implicitHeight: gaugeCol.implicitHeight + 28
                    ColumnLayout {
                        id: gaugeCol
                        anchors.fill: parent
                        spacing: 12
                        TqSectionHeader {
                            title: "软件渲染压测 (20Hz 实时刷新)"
                            TqBadge { text: workspace.measuredFps + " FPS"; tone: "ok" }
                            TqToggle {
                                checked: workspace.stressRunning
                                text: "压测"
                                onToggled: workspace.stressRunning = checked
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 14
                            TqAnimatedNumber { value: workspace.demoProgress * 100; decimals: 1; suffix: "%"; font.pixelSize: 24 }
                            TqRadialProgress { value: workspace.demoProgress; implicitWidth: 40; implicitHeight: 40 }
                            TqProgressBar { Layout.fillWidth: true; value: workspace.demoProgress }
                        }
                        TqSparkline {
                            Layout.fillWidth: true
                            implicitHeight: 140
                            values: workspace.sparkSamples
                            minValue: 0
                            maxValue: 100
                        }
                    }
                }
            }
        }
    }

    Component {
        id: keypadComp
        TqKeypad {}
    }

    Component {
        id: layerOneComp
        ColumnLayout {
            property var layerHost: null
            spacing: 12
            Text { text: "支持多级入栈与 ← 返回动画"; font.family: TqTheme.fontFamily; font.pixelSize: 13; color: TqTheme.textPrimary }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                TqButton {
                    text: "进入第二层 →"
                    variant: "primary"
                    onClicked: if (layerHost) layerHost.openConfirm("第二层确认", "点击 ← 返回第一层，或直接确认。", "确认", false, function() { toastHost.show("已确认", "ok") })
                }
            }
        }
    }

    TqPopupMenu {
        id: sharedMenu
        anchors.fill: parent
    }

    TqPopupMenu {
        id: galleryMenu
        anchors.fill: parent
        menuWidth: 210
        subMenuWidth: 185
        footerText: "TactileQuick 1.0"
        items: [
            { label: "深色模式", icon: TqTheme.darkMode ? "☀" : "☾", toggle: true, checked: TqTheme.darkMode, value: "dark" },
            { label: "精简动效", icon: "⚡", toggle: true, checked: TqMotion.reduceAnimations, value: "motion" },
            { type: "separator" },
            {
                label: "更多",
                icon: "⋮",
                submenu: [
                    { label: "跳到压测页", icon: "◈", value: "goto_bench" },
                    { label: "触发 Toast", icon: "★", value: "demo_toast" }
                ]
            }
        ]
        onItemTriggered: function(val) {
            if (val === "dark") TqTheme.darkMode = !TqTheme.darkMode
            else if (val === "motion") TqMotion.reduceAnimations = !TqMotion.reduceAnimations
            else if (val === "goto_bench") workspace.currentPage = 4
            else if (val === "demo_toast") toastHost.show("来自级联菜单", "accent")
        }
    }

    TqLayerStack {
        id: layerStack
        anchors.fill: parent
    }

    TqToastHost {
        id: toastHost
        anchors.fill: parent
        onActionTriggered: function(aid) {
            toastHost.show("执行动作: " + aid, "neutral")
        }
    }
}
