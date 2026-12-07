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

                    TqIconButton {
                        id: menuBtn
                        iconName: "menu"
                        variant: "ghost"
                        onClicked: {
                            var pt = menuBtn.mapToItem(galleryMenu, 0, menuBtn.height + 4)
                            galleryMenu.openAt(pt.x, pt.y)
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "TactileQuick"
                        font.family: TqTheme.fontFamily
                        font.pixelSize: TqTheme.sp(14)
                        font.weight: Font.DemiBold
                        color: TqTheme.textPrimary
                        elide: Text.ElideRight
                    }
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    iconName: "grid"
                    text: "基础控件"
                    active: workspace.currentPage === 0
                    onClicked: workspace.currentPage = 0
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    iconName: "swap"
                    text: "导航与菜单"
                    active: workspace.currentPage === 1
                    onClicked: workspace.currentPage = 1
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    iconName: "keyboard"
                    text: "表单与输入"
                    active: workspace.currentPage === 2
                    onClicked: workspace.currentPage = 2
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    iconName: "list"
                    text: "弹层与重排"
                    badgeCount: 2
                    badgeTone: "accent"
                    active: workspace.currentPage === 3
                    onClicked: workspace.currentPage = 3
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    iconName: "bolt"
                    text: "仪表与压测"
                    active: workspace.currentPage === 4
                    onClicked: workspace.currentPage = 4
                }

                TqSideNavButton {
                    Layout.fillWidth: true
                    iconName: "sliders"
                    text: "高级组件"
                    active: workspace.currentPage === 5
                    onClicked: workspace.currentPage = 5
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
            onInteractiveBackTriggered: function(idx) { workspace.currentPage = idx }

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
                        spacing: 6
                        TqSectionHeader { title: "图标按钮、列表与工程数据表" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            TqIconButton { iconName: "settings"; variant: "tonal"; onClicked: toastHost.show("图标按钮", "accent") }
                            TqIconButton { iconName: "swap"; text: "总线"; variant: "tonal"; onClicked: workspace.currentPage = 1 }
                            TqIconButton { iconName: "bolt"; text: "压测"; variant: "primary"; onClicked: workspace.currentPage = 4 }
                            Item { Layout.fillWidth: true }
                            TqDropdown {
                                menuHost: sharedMenu
                                items: [
                                    { label: "默认强调色", value: "default" },
                                    { label: "工业青 (Teal)", value: "teal" },
                                    { label: "琥珀 (Amber)", value: "amber" },
                                    { label: "天蓝 (Blue)", value: "blue" },
                                    { label: "紫罗兰 (Purple)", value: "purple" }
                                ]
                                onActivated: function(idx, val) { TqTheme.accentPreset = val }
                            }
                            TqDropdown {
                                implicitWidth: 110
                                menuHost: sharedMenu
                                items: [
                                    { label: "90%", value: 0.90 },
                                    { label: "100%", value: 1.00 },
                                    { label: "115%", value: 1.15 }
                                ]
                                currentIndex: 1
                                onActivated: function(idx, val) { TqTheme.uiScale = val }
                            }
                        }
                        TqListItem { Layout.fillWidth: true; avatarGlyph: "C"; title: "can0"; valueText: "500 kbps"; badgeText: "UP"; badgeTone: "ok"; active: true }
                        TqListItem { Layout.fillWidth: true; avatarGlyph: "U"; avatarColor: TqTheme.ok; title: "uart1"; valueText: "115200"; showChevron: true }
                        TqTable {
                            Layout.fillWidth: true
                            implicitHeight: 165
                            columns: [
                                { key: "node", title: "节点", width: 90, mono: true },
                                { key: "proto", title: "协议", width: 90, mono: true },
                                { key: "rate", title: "波特率", width: 96, mono: true },
                                { key: "state", title: "状态" }
                            ]
                            rows: [
                                { node: "can0", proto: "CAN-FD", rate: 500000, state: "ONLINE" },
                                { node: "can1", proto: "CAN-FD", rate: 250000, state: "ONLINE" },
                                { node: "uart1", proto: "RS485", rate: 115200, state: "IDLE" }
                            ]
                            onRowClicked: function(idx, row) { toastHost.show("选中: " + row.node, "accent") }
                        }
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
                            TqPasswordField {
                                Layout.fillWidth: true
                                label: "工程模式口令"
                                text: "t153-admin"
                            }
                            TqNumberInput {
                                Layout.preferredWidth: 180
                                label: "心跳周期"
                                value: 500
                                minValue: 100
                                maxValue: 5000
                                step: 100
                                unit: "ms"
                            }
                            ColumnLayout {
                                spacing: 4
                                Text { text: "定时周期"; font.family: TqTheme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; color: TqTheme.textMuted }
                                TqTimeInput {}
                            }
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

            // Page 5: P0 & P1 Advanced Components
            TqScrollArea {
                padding: 16

                TqCard {
                    width: parent.width
                    implicitHeight: advFormCol.implicitHeight + 28
                    ColumnLayout {
                        id: advFormCol
                        anchors.fill: parent
                        spacing: 12
                        TqSectionHeader { title: "高级输入与标签选择" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            TqMaskedInput {
                                Layout.fillWidth: true
                                preset: "ipv4"
                                label: "IPv4 地址"
                                text: "192.168.10.50"
                            }
                            TqMaskedInput {
                                Layout.fillWidth: true
                                preset: "mac"
                                label: "MAC 地址"
                                text: "AA:BB:CC:DD:EE:FF"
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            TqComboBox {
                                Layout.fillWidth: true
                                label: "单选节点"
                                items: ["can0 · 500kbps", "can1 · 250kbps", "uart1 · 115200", "eth0 · 1000M"]
                                currentIndex: 0
                            }
                            TqComboBox {
                                Layout.fillWidth: true
                                label: "多选通道"
                                multiSelect: true
                                items: [
                                    { label: "CAN0", value: "can0" },
                                    { label: "UART1", value: "uart1" },
                                    { label: "RPMSG", value: "rpmsg" },
                                    { label: "GMAC", value: "gmac" }
                                ]
                                selectedValues: ["can0", "rpmsg"]
                            }
                        }
                        TqTextArea {
                            Layout.fillWidth: true
                            label: "指令备注"
                            placeholderText: "支持 Ctrl+Enter 提交..."
                            maxLength: 120
                            onSubmitted: toastHost.show("已提交备注", "ok")
                        }
                    }
                }

                TqCard {
                    width: parent.width
                    implicitHeight: advOverlayCol.implicitHeight + 28
                    ColumnLayout {
                        id: advOverlayCol
                        anchors.fill: parent
                        spacing: 12
                        TqSectionHeader { title: "抽屉、底部表、滑动操作与骨架屏" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            TqButton { text: "右侧抽屉"; variant: "primary"; onClicked: demoDrawer.open() }
                            TqButton { text: "底部动作表"; variant: "tonal"; onClicked: demoSheet.open() }
                            TqButton { text: "撤销倒计时 Toast"; variant: "tonal"; onClicked: toastHost.show("已归档 2 条日志", "warn", 4000, "撤销", "undo_archive") }
                        }
                        TqSwipeItem {
                            Layout.fillWidth: true
                            leftActions: [{ id: "pin", label: "置顶", iconName: "pin", tone: "accent" }]
                            rightActions: [
                                { id: "archive", label: "归档", iconName: "archive", tone: "warn" },
                                { id: "delete", label: "删除", iconName: "trash", tone: "danger" }
                            ]
                            onActionTriggered: function(aid) { toastHost.show("滑动动作: " + aid, "accent") }
                            TqListItem {
                                anchors.fill: parent
                                avatarGlyph: "S"
                                title: "向左或向右滑动此行"
                                valueText: "SwipeItem"
                                showChevron: true
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            TqSkeleton { shape: "circle"; implicitWidth: 40; implicitHeight: 40 }
                            TqSkeleton { Layout.fillWidth: true; shape: "text"; lines: 2 }
                        }
                    }
                }

                TqCard {
                    width: parent.width
                    implicitHeight: advTableCol.implicitHeight + 28
                    ColumnLayout {
                        id: advTableCol
                        anchors.fill: parent
                        spacing: 10
                        TqSectionHeader {
                            title: "多选表格与高亮筛选"
                            TqSearchBar {
                                id: tableHighlightSearch
                                implicitWidth: 180
                                placeholderText: "高亮..."
                            }
                        }
                        TqTable {
                            Layout.fillWidth: true
                            implicitHeight: 190
                            multiSelect: true
                            highlightText: tableHighlightSearch.text
                            batchActions: [
                                { id: "ack", label: "确认", tone: "primary" },
                                { id: "del", label: "清除", tone: "danger" }
                            ]
                            columns: [
                                { key: "node", title: "节点", width: 90, mono: true },
                                { key: "proto", title: "协议", width: 90, mono: true },
                                { key: "detail", title: "详情" }
                            ]
                            rows: [
                                { node: "can0", proto: "CAN-FD", detail: "Bus load 32% nominal" },
                                { node: "uart1", proto: "Modbus", detail: "Slave 0x04 timeout" },
                                { node: "eth0", proto: "GMAC", detail: "Link 1000Mbps full" }
                            ]
                            onBatchActionTriggered: function(aid, indices) {
                                toastHost.show(aid + " (" + indices.length + ")", "ok")
                            }
                        }
                    }
                }

                TqCard {
                    width: parent.width
                    implicitHeight: splitPreviewCol.implicitHeight + 28
                    ColumnLayout {
                        id: splitPreviewCol
                        anchors.fill: parent
                        spacing: 10
                        TqSectionHeader {
                            title: "自适应分栏壳层"
                            TqButton {
                                text: demoSplit.inspectorOpen ? "隐藏详情栏" : "展开详情栏"
                                compact: true
                                variant: "tonal"
                                onClicked: demoSplit.inspectorOpen = !demoSplit.inspectorOpen
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 150
                            radius: TqTheme.radiusMd
                            border.width: 1
                            border.color: TqTheme.outline
                            clip: true

                            TqSplitLayout {
                                id: demoSplit
                                anchors.fill: parent
                                sidebarWidth: 150
                                minSidebarWidth: 120
                                maxSidebarWidth: 220
                                inspectorWidth: 160
                                wideBreakpoint: 540
                                compactBreakpoint: 380
                                sidebarData: ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    Text { text: "Sidebar (" + demoSplit.layoutMode + ")"; font.family: TqTheme.monoFontFamily; font.pixelSize: TqTheme.sp(12); color: TqTheme.textMuted }
                                    Item { Layout.fillHeight: true }
                                }
                                mainData: Item {
                                    anchors.fill: parent
                                    Text { anchors.centerIn: parent; text: "Main Workspace"; font.family: TqTheme.fontFamily; font.pixelSize: TqTheme.sp(13); color: TqTheme.textPrimary }
                                }
                                inspectorData: Item {
                                    anchors.fill: parent
                                    Text { anchors.centerIn: parent; text: "Inspector"; font.family: TqTheme.monoFontFamily; font.pixelSize: TqTheme.sp(12); color: TqTheme.accent }
                                }
                            }
                        }
                    }
                }

                TqCard {
                    width: parent.width
                    implicitHeight: colorizerCol.implicitHeight + 28
                    ColumnLayout {
                        id: colorizerCol
                        anchors.fill: parent
                        spacing: 10
                        TqSectionHeader {
                            title: "动态 HSV 色板与独立副窗"
                            TqBadge {
                                text: "WCAG " + TqTheme.contrastRatio(TqTheme.accent, TqTheme.accentText).toFixed(1) + ":1"
                                tone: "accent"
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Repeater {
                                model: [
                                    { label: "Crimson", color: "#E11D48" },
                                    { label: "Emerald", color: "#10B981" },
                                    { label: "Cyan", color: "#06B6D4" },
                                    { label: "Indigo", color: "#6366F1" }
                                ]
                                delegate: TqButton {
                                    required property var modelData
                                    text: modelData.label
                                    compact: true
                                    variant: (TqTheme.accentPreset === "custom" && String(TqTheme.customAccent).toLowerCase() === modelData.color.toLowerCase()) ? "primary" : "tonal"
                                    onClicked: {
                                        TqTheme.customAccent = modelData.color
                                        TqTheme.accentPreset = "custom"
                                    }
                                }
                            }
                            TqButton {
                                text: "默认"
                                compact: true
                                variant: "ghost"
                                onClicked: TqTheme.accentPreset = "default"
                            }
                            Item { Layout.fillWidth: true }
                            TqButton {
                                text: "独立副窗 / 入栈"
                                variant: "primary"
                                onClicked: demoPanelHost.open()
                            }
                        }
                    }
                }

                TqCard {
                    width: parent.width
                    implicitHeight: streamCol.implicitHeight + 28
                    ColumnLayout {
                        id: streamCol
                        anchors.fill: parent
                        spacing: 10
                        property int nextMsgId: 7
                        TqSectionHeader {
                            title: "流式列表（贴底锁定与未读回底）"
                            TqButton {
                                text: "追加一条"
                                compact: true
                                variant: "primary"
                                onClicked: {
                                    streamModel.append({
                                        title: "Frame #" + streamCol.nextMsgId,
                                        meta: "can0 · OK"
                                    })
                                    streamCol.nextMsgId += 1
                                }
                            }
                            TqButton {
                                text: "滚至顶部"
                                compact: true
                                variant: "tonal"
                                onClicked: demoStream.listView.contentY = 0
                            }
                        }
                        ListModel {
                            id: streamModel
                            ListElement { title: "Frame #1"; meta: "can0 · OK" }
                            ListElement { title: "Frame #2"; meta: "can0 · OK" }
                            ListElement { title: "Frame #3"; meta: "uart1 · OK" }
                            ListElement { title: "Frame #4"; meta: "eth0 · UP" }
                            ListElement { title: "Frame #5"; meta: "can0 · OK" }
                            ListElement { title: "Frame #6"; meta: "rpmsg · 12μs" }
                        }
                        TqStreamListView {
                            id: demoStream
                            Layout.fillWidth: true
                            implicitHeight: 165
                            stickEdge: "bottom"
                            spacing: 4
                            model: streamModel
                            floatingSectionText: "LIVE · " + demoStream.count + " 条"
                            delegate: Rectangle {
                                required property string title
                                required property string meta
                                width: demoStream.listView.width
                                height: 34
                                radius: TqTheme.radiusSm
                                color: TqTheme.surfaceAlt
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    Text {
                                        Layout.fillWidth: true
                                        text: title
                                        font.family: TqTheme.monoFontFamily
                                        font.pixelSize: TqTheme.sp(12)
                                        color: TqTheme.textPrimary
                                    }
                                    Text {
                                        text: meta
                                        font.family: TqTheme.monoFontFamily
                                        font.pixelSize: TqTheme.sp(12)
                                        color: TqTheme.accent
                                    }
                                }
                            }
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
            TqInputField {
                Layout.fillWidth: true
                label: "第一层草稿（进入第二层再返回，内容保持）"
                text: "保持状态测试"
            }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                TqButton {
                    text: "进入第二层 →"
                    variant: "primary"
                    onClicked: if (layerHost) layerHost.openConfirm("第二层确认", "点击 ← 返回第一层，草稿内容仍在。", "确认", false, function() { toastHost.show("已确认", "ok") })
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
        footerText: "TactileQuick 2.0"
        items: [
            { label: "深色模式", iconName: TqTheme.darkMode ? "sun" : "moon", toggle: true, checked: TqTheme.darkMode, value: "dark" },
            { label: "精简动效", iconName: "bolt", toggle: true, checked: TqMotion.reduceAnimations, value: "motion" },
            { type: "separator" },
            {
                label: "更多",
                iconName: "more",
                submenu: [
                    { label: "跳到压测页", iconName: "bolt", value: "goto_bench" },
                    { label: "高级组件页", iconName: "sliders", value: "goto_adv" },
                    { label: "触发 Toast", iconName: "star", value: "demo_toast" }
                ]
            }
        ]
        onItemTriggered: function(val) {
            if (val === "dark") TqTheme.darkMode = !TqTheme.darkMode
            else if (val === "motion") TqMotion.reduceAnimations = !TqMotion.reduceAnimations
            else if (val === "goto_bench") workspace.currentPage = 4
            else if (val === "goto_adv") workspace.currentPage = 5
            else if (val === "demo_toast") toastHost.show("来自级联菜单", "accent")
        }
    }

    TqDrawer {
        id: demoDrawer
        anchors.fill: parent
        title: "节点详情抽屉"
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12
            TqListItem { Layout.fillWidth: true; avatarGlyph: "T"; title: "T153-Node"; valueText: "ONLINE"; badgeText: "OK"; badgeTone: "ok" }
            TqMaskedInput { Layout.fillWidth: true; preset: "ipv4"; label: "管理 IP"; text: "192.168.10.50" }
            Item { Layout.fillHeight: true }
            TqButton { Layout.fillWidth: true; text: "关闭"; variant: "tonal"; onClicked: demoDrawer.close() }
        }
    }

    TqBottomSheet {
        id: demoSheet
        anchors.fill: parent
        title: "快捷操作"
        sheetHeight: 240
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 10
            TqListItem { Layout.fillWidth: true; title: "导出诊断包"; showChevron: true; onClicked: { demoSheet.close(); toastHost.show("开始导出", "ok") } }
            TqListItem { Layout.fillWidth: true; title: "重置采样缓存"; showChevron: true; onClicked: { demoSheet.close(); toastHost.show("缓存已清理", "accent") } }
            Item { Layout.fillHeight: true }
        }
    }

    Component {
        id: panelDemoComp
        ColumnLayout {
            property var panelHost: null
            property var toastHost: null
            spacing: 12
            TqListItem { Layout.fillWidth: true; avatarGlyph: "P"; title: "SeparatePanel Host"; valueText: (panelHost && panelHost.detached && !TqUiProfile.embedded) ? "独立窗口" : "主窗入栈"; badgeText: "OK"; badgeTone: "ok" }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Item { Layout.fillWidth: true }
                TqButton {
                    visible: !TqUiProfile.embedded
                    text: (panelHost && panelHost.detached) ? "切回主窗入栈" : "拆出独立窗口"
                    variant: "tonal"
                    onClicked: if (panelHost) panelHost.toggleDetach()
                }
                TqButton {
                    text: "关闭"
                    variant: "primary"
                    onClicked: if (panelHost) panelHost.close()
                }
            }
        }
    }

    TqPanelHost {
        id: demoPanelHost
        title: "双宿主面板"
        panelWidth: 440
        panelHeight: 240
        layerStack: layerStack
        contentComponent: panelDemoComp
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
