import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Dialogs
import QtQuick.Layouts
import SrtRenamerQml

ApplicationWindow {
    id: window
    width: 980
    height: 680
    minimumWidth: 720
    minimumHeight: 480
    visible: true
    title: "SRT → TXT"

    property bool darkMode: false
    Material.theme: darkMode ? Material.Dark : Material.Light
    Material.accent: Material.Indigo
    Material.primary: Material.Indigo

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
        standardButtons: Dialog.Yes | Dialog.No
        Label {
            text: "将已勾选的 " + controller.checkedCount + " 个 .srt 文件原地重命名为 .txt？"
        }
        onAccepted: controller.renameSelected()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // 1. 目录选择卡片
        Pane {
            Layout.fillWidth: true
            Material.elevation: 1
            padding: 12

            ColumnLayout {
                anchors.fill: parent
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Button {
                        text: "+ 添加目录"
                        onClicked: folderDialog.open()
                    }
                    ToolButton {
                        text: "清空"
                        enabled: controller.directories.length > 0
                        onClicked: controller.clearDirectories()
                    }
                    CheckBox {
                        text: "含子目录"
                        checked: controller.recursive
                        onToggled: controller.recursive = checked
                    }
                    Item { Layout.fillWidth: true }
                    Switch {
                        text: "深色"
                        checked: window.darkMode
                        onToggled: window.darkMode = checked
                    }
                    Button {
                        text: "扫描 SRT"
                        highlighted: true
                        enabled: controller.directories.length > 0
                        onClicked: controller.scan()
                    }
                }

                ListView {
                    id: dirListView
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(contentHeight, 112)
                    visible: controller.directories.length > 0
                    clip: true
                    spacing: 4
                    model: controller.directories

                    ScrollBar.vertical: ScrollBar {}

                    delegate: RowLayout {
                        required property int index
                        required property string modelData
                        width: dirListView.width
                        height: 32
                        spacing: 8

                        Label {
                            Layout.fillWidth: true
                            text: modelData
                            elide: Text.ElideMiddle
                        }
                        ToolButton {
                            text: "×"
                            implicitWidth: 32
                            implicitHeight: 32
                            onClicked: controller.removeDirectoryAt(index)
                        }
                    }
                }
            }
        }

        // 2. SRT 文件勾选卡片
        Pane {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Material.elevation: 1
            padding: 12

            ColumnLayout {
                anchors.fill: parent
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    ToolButton {
                        text: "全选"
                        enabled: controller.totalCount > 0
                        onClicked: controller.selectAllVisible()
                    }
                    ToolButton {
                        text: "全不选"
                        enabled: controller.totalCount > 0
                        onClicked: controller.deselectAllVisible()
                    }
                    ToolButton {
                        text: "反选"
                        enabled: controller.totalCount > 0
                        onClicked: controller.invertVisible()
                    }
                    TextField {
                        Layout.fillWidth: true
                        placeholderText: "筛选文件名或目录..."
                        text: controller.filterText
                        onTextEdited: controller.filterText = text
                    }
                }

                ListView {
                    id: fileListView
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: controller.fileModel

                    ScrollBar.vertical: ScrollBar {}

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
                        height: 52
                        onClicked: controller.toggleVisibleRow(index)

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
                                    text: fileName
                                    elide: Text.ElideRight
                                    font.weight: Font.Medium
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: dirPath
                                    elide: Text.ElideMiddle
                                    opacity: 0.65
                                    font.pixelSize: 12
                                }
                            }

                            Label {
                                text: sizeText
                                opacity: 0.7
                                Layout.preferredWidth: 72
                                horizontalAlignment: Text.AlignRight
                            }

                            Label {
                                text: statusText
                                Layout.preferredWidth: 110
                                horizontalAlignment: Text.AlignRight
                                color: statusText === "已重命名"
                                       ? Material.color(Material.Green)
                                       : (statusText.indexOf("失败") === 0
                                          ? Material.color(Material.Red)
                                          : window.palette.windowText)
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
                elide: Text.ElideRight
                opacity: 0.75
            }

            Button {
                text: "重命名为 .txt (" + controller.checkedCount + ")"
                highlighted: true
                enabled: controller.checkedCount > 0
                onClicked: confirmDialog.open()
            }
        }
    }
}
