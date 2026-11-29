import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Window
import SrtRenamerQml

ApplicationWindow {
    id: window
    width: 1000
    height: 700
    minimumWidth: 740
    minimumHeight: 500
    visible: true
    title: "SRT → TXT"

    flags: Qt.Window | Qt.FramelessWindowHint | Qt.WindowSystemMenuHint | Qt.WindowMinimizeButtonHint | Qt.WindowMaximizeButtonHint

    property bool darkMode: false
    readonly property color canvasColor: darkMode ? "#111318" : "#F3F5FA"
    readonly property color cardColor: darkMode ? "#1B1E26" : "#FFFFFF"
    readonly property color tonalColor: darkMode ? "#252A36" : "#E8EDF7"
    readonly property color outlineColor: darkMode ? "#2D3342" : "#DCE2EE"
    readonly property color mutedTextColor: darkMode ? "#9AA3B5" : "#5F6B7E"
    readonly property color primaryTextColor: darkMode ? "#E6EAF2" : "#1A1E29"
    readonly property color hoverOverlayColor: darkMode ? "#262B38" : "#E6ECF7"

    color: canvasColor
    font.family: "Noto Sans SC"
    font.pixelSize: 14

    Material.theme: darkMode ? Material.Dark : Material.Light
    Material.accent: Material.Indigo
    Material.primary: Material.Indigo
    Material.background: canvasColor

    SrtController {
        id: controller
    }

    FolderDialog {
        id: folderDialog
        title: "选择目录"
        currentFolder: controller.defaultBrowseUrl
        onAccepted: controller.addDirectory(selectedFolder)
    }

    Dialog {
        id: confirmDialog
        title: "确认重命名"
        modal: true
        anchors.centerIn: parent
        Material.roundedScale: Material.LargeScale
        standardButtons: Dialog.Yes | Dialog.No
        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 90; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; from: 0.96; to: 1.0; duration: 100; easing.type: Easing.OutCubic }
        }
        exit: Transition {
            NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 80; easing.type: Easing.InCubic }
        }
        Label {
            text: "将已勾选的 " + controller.checkedCount + " 个 .srt 文件原地重命名为 .txt？"
        }
        onAccepted: controller.renameSelected()
    }

    // 主体结构：自定义 Material Top App Bar + 内容区
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        AppTitleBar {
            Layout.fillWidth: true
            targetWindow: window
            darkMode: window.darkMode
            barColor: window.cardColor
            dividerColor: window.outlineColor
            textColor: window.primaryTextColor
            hoverColor: window.hoverOverlayColor
            onToggleDarkMode: window.darkMode = !window.darkMode
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 16
            spacing: 12

            // 1. 目录卡片（M3 Outlined Card）
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: dirCol.implicitHeight + 28
                radius: 16
                color: window.cardColor
                border.color: window.outlineColor
                border.width: 1

                ColumnLayout {
                    id: dirCol
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Button {
                            text: "+ 添加目录"
                            Material.roundedScale: Material.FullScale
                            Material.elevation: 0
                            Material.background: window.tonalColor
                            Material.foreground: window.primaryTextColor
                            onClicked: folderDialog.open()
                        }

                        Button {
                            text: "清空"
                            flat: true
                            Material.roundedScale: Material.FullScale
                            enabled: controller.directories.length > 0
                            onClicked: controller.clearDirectories()
                        }

                        CheckBox {
                            text: "含子目录"
                            checked: controller.recursive
                            onToggled: controller.recursive = checked
                        }

                        Item { Layout.fillWidth: true }

                        Button {
                            text: "扫描 SRT"
                            highlighted: true
                            Material.roundedScale: Material.FullScale
                            Material.elevation: 0
                            enabled: controller.directories.length > 0
                            onClicked: controller.scan()
                        }
                    }

                    ListView {
                        id: dirListView
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.min(contentHeight, 120)
                        visible: controller.directories.length > 0
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        spacing: 6
                        model: controller.directories

                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: Rectangle {
                            required property int index
                            required property string modelData
                            width: dirListView.width
                            height: 36
                            radius: 10
                            color: window.tonalColor

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 6
                                spacing: 8

                                Label {
                                    Layout.fillWidth: true
                                    text: modelData
                                    color: window.primaryTextColor
                                    font.pixelSize: 13
                                    elide: Text.ElideMiddle
                                }

                                ToolButton {
                                    text: "×"
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    Material.roundedScale: Material.FullScale
                                    onClicked: controller.removeDirectoryAt(index)
                                }
                            }
                        }
                    }
                }
            }

            // 2. SRT 文件勾选卡片
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 16
                color: window.cardColor
                border.color: window.outlineColor
                border.width: 1

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Button {
                            text: "全选"
                            flat: true
                            Material.roundedScale: Material.FullScale
                            enabled: controller.totalCount > 0
                            onClicked: controller.selectAllVisible()
                        }

                        Button {
                            text: "全不选"
                            flat: true
                            Material.roundedScale: Material.FullScale
                            enabled: controller.totalCount > 0
                            onClicked: controller.deselectAllVisible()
                        }

                        Button {
                            text: "反选"
                            flat: true
                            Material.roundedScale: Material.FullScale
                            enabled: controller.totalCount > 0
                            onClicked: controller.invertVisible()
                        }

                        // M3 Search Bar（自定义极速聚焦/失焦过渡，避免 Material 默认 300ms 浮动标签慢动画）
                        Rectangle {
                            id: searchBox
                            Layout.fillWidth: true
                            implicitHeight: 38
                            radius: 19
                            color: filterInput.activeFocus ? window.cardColor : window.tonalColor
                            border.width: filterInput.activeFocus ? 2 : 1
                            border.color: filterInput.activeFocus ? Material.accentColor : window.outlineColor

                            Behavior on color { ColorAnimation { duration: 60 } }
                            Behavior on border.color { ColorAnimation { duration: 60 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 6
                                spacing: 6

                                Item {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true

                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        text: "筛选文件名或目录..."
                                        color: window.mutedTextColor
                                        font.pixelSize: 13
                                        elide: Text.ElideRight
                                        visible: filterInput.text.length === 0
                                    }

                                    TextInput {
                                        id: filterInput
                                        anchors.fill: parent
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: window.primaryTextColor
                                        selectionColor: Material.accentColor
                                        selectedTextColor: "#FFFFFF"
                                        font.family: window.font.family
                                        font.pixelSize: 13
                                        clip: true
                                        selectByMouse: true
                                        text: controller.filterText
                                        onTextEdited: controller.filterText = text
                                        Keys.onEscapePressed: {
                                            if (text.length > 0) {
                                                text = ""
                                                controller.filterText = ""
                                            } else {
                                                focus = false
                                            }
                                        }
                                    }
                                }

                                AbstractButton {
                                    id: clearFilterBtn
                                    visible: filterInput.text.length > 0
                                    implicitWidth: 26
                                    implicitHeight: 26
                                    hoverEnabled: true
                                    onClicked: {
                                        filterInput.text = ""
                                        controller.filterText = ""
                                        filterInput.forceActiveFocus()
                                    }
                                    background: Rectangle {
                                        radius: 13
                                        color: clearFilterBtn.hovered ? window.hoverOverlayColor : "transparent"
                                        Behavior on color { ColorAnimation { duration: 45 } }
                                    }
                                    contentItem: Label {
                                        text: "✕"
                                        font.pixelSize: 11
                                        color: window.mutedTextColor
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }
                        }
                    }

                    ListView {
                        id: fileListView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        spacing: 4
                        model: controller.fileModel

                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: ItemDelegate {
                            id: rowDelegate
                            required property int index
                            required property string fileName
                            required property string dirPath
                            required property string sizeText
                            required property string statusText
                            required property bool isChecked
                            required property bool isCheckable

                            width: fileListView.width
                            height: 58
                            Material.roundedScale: Material.MediumScale
                            onClicked: controller.toggleVisibleRow(index)

                            background: Rectangle {
                                radius: 12
                                color: rowDelegate.hovered
                                       ? window.hoverOverlayColor
                                       : (rowDelegate.isChecked ? Qt.alpha(Material.accentColor, window.darkMode ? 0.12 : 0.06) : "transparent")
                            }

                            contentItem: RowLayout {
                                spacing: 10

                                CheckBox {
                                    enabled: rowDelegate.isCheckable
                                    checked: rowDelegate.isChecked
                                    onToggled: controller.setVisibleRowChecked(rowDelegate.index, checked)
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Label {
                                        Layout.fillWidth: true
                                        text: rowDelegate.fileName
                                        color: window.primaryTextColor
                                        elide: Text.ElideRight
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        text: rowDelegate.dirPath
                                        color: window.mutedTextColor
                                        elide: Text.ElideMiddle
                                        font.pixelSize: 12
                                    }
                                }

                                Label {
                                    text: rowDelegate.sizeText
                                    color: window.mutedTextColor
                                    font.pixelSize: 12
                                    Layout.preferredWidth: 72
                                    horizontalAlignment: Text.AlignRight
                                }

                                Rectangle {
                                    readonly property bool isOk: rowDelegate.statusText === "已重命名"
                                    readonly property bool isErr: rowDelegate.statusText.indexOf("失败") === 0
                                    readonly property bool isSkip: rowDelegate.statusText.indexOf("已跳过") === 0

                                    radius: 12
                                    implicitHeight: 24
                                    implicitWidth: Math.max(68, statusLbl.implicitWidth + 16)
                                    color: isOk
                                           ? (window.darkMode ? "#1A3826" : "#E6F4EA")
                                           : (isErr
                                              ? (window.darkMode ? "#3D1E20" : "#FCE8E6")
                                              : (isSkip
                                                 ? (window.darkMode ? "#3B2F16" : "#FEF7E0")
                                                 : window.tonalColor))

                                    Label {
                                        id: statusLbl
                                        anchors.centerIn: parent
                                        text: rowDelegate.statusText
                                        font.pixelSize: 12
                                        color: parent.isOk
                                               ? (window.darkMode ? "#81C995" : "#137333")
                                               : (parent.isErr
                                                  ? (window.darkMode ? "#F28B82" : "#C5221F")
                                                  : (parent.isSkip
                                                     ? (window.darkMode ? "#FDD663" : "#B06000")
                                                     : window.mutedTextColor))
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // 3. 底部执行栏
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Label {
                    Layout.fillWidth: true
                    text: controller.statusMessage
                    color: window.mutedTextColor
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }

                Button {
                    text: "重命名为 .txt (" + controller.checkedCount + ")"
                    highlighted: true
                    Material.roundedScale: Material.FullScale
                    Material.elevation: 0
                    enabled: controller.checkedCount > 0
                    onClicked: confirmDialog.open()
                }
            }
        }
    }

    // 非最大化状态下的外框 1px 轮廓线 + 四边/四角拉伸热区
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: window.outlineColor
        border.width: window.visibility === Window.Maximized ? 0 : 1
    }

    Item {
        id: resizeHandles
        anchors.fill: parent
        visible: window.visibility !== Window.Maximized
        readonly property int edge: 6
        readonly property int corner: 10

        MouseArea {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: parent.corner; anchors.rightMargin: parent.corner
            height: parent.edge
            cursorShape: Qt.SizeVerCursor
            onPressed: window.startSystemResize(Qt.TopEdge)
        }
        MouseArea {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.leftMargin: parent.corner; anchors.rightMargin: parent.corner
            height: parent.edge
            cursorShape: Qt.SizeVerCursor
            onPressed: window.startSystemResize(Qt.BottomEdge)
        }
        MouseArea {
            anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.left: parent.left
            anchors.topMargin: parent.corner; anchors.bottomMargin: parent.corner
            width: parent.edge
            cursorShape: Qt.SizeHorCursor
            onPressed: window.startSystemResize(Qt.LeftEdge)
        }
        MouseArea {
            anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.right: parent.right
            anchors.topMargin: parent.corner; anchors.bottomMargin: parent.corner
            width: parent.edge
            cursorShape: Qt.SizeHorCursor
            onPressed: window.startSystemResize(Qt.RightEdge)
        }
        MouseArea {
            anchors.left: parent.left; anchors.top: parent.top
            width: parent.corner; height: parent.corner
            cursorShape: Qt.SizeFDiagCursor
            onPressed: window.startSystemResize(Qt.LeftEdge | Qt.TopEdge)
        }
        MouseArea {
            anchors.right: parent.right; anchors.top: parent.top
            width: parent.corner; height: parent.corner
            cursorShape: Qt.SizeBDiagCursor
            onPressed: window.startSystemResize(Qt.RightEdge | Qt.TopEdge)
        }
        MouseArea {
            anchors.left: parent.left; anchors.bottom: parent.bottom
            width: parent.corner; height: parent.corner
            cursorShape: Qt.SizeBDiagCursor
            onPressed: window.startSystemResize(Qt.LeftEdge | Qt.BottomEdge)
        }
        MouseArea {
            anchors.right: parent.right; anchors.bottom: parent.bottom
            width: parent.corner; height: parent.corner
            cursorShape: Qt.SizeFDiagCursor
            onPressed: window.startSystemResize(Qt.RightEdge | Qt.BottomEdge)
        }
    }
}
