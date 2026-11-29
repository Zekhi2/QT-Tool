import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtQuick.Window

Rectangle {
    id: bar

    required property Window targetWindow
    required property bool darkMode
    required property color barColor
    required property color dividerColor
    required property color textColor
    required property color hoverColor

    signal toggleDarkMode()

    implicitHeight: 48
    color: barColor

    // 底部 1px 分隔线
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: bar.dividerColor
    }

    // 标题栏空白区拖拽移动 + 双击最大化/还原
    Item {
        anchors.fill: parent

        DragHandler {
            target: null
            onActiveChanged: {
                if (active) {
                    bar.targetWindow.startSystemMove()
                }
            }
        }

        TapHandler {
            onDoubleTapped: {
                if (bar.targetWindow.visibility === Window.Maximized) {
                    bar.targetWindow.showNormal()
                } else {
                    bar.targetWindow.showMaximized()
                }
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 18
        anchors.rightMargin: 8
        spacing: 6

        Rectangle {
            width: 10
            height: 10
            radius: 5
            color: Material.accentColor
        }

        Label {
            text: bar.targetWindow.title
            font.pixelSize: 15
            font.weight: Font.Medium
            color: bar.textColor
            Layout.leftMargin: 4
        }

        Item { Layout.fillWidth: true }

        // 深浅色切换按钮（Material 胶囊）
        AbstractButton {
            id: themeBtn
            implicitHeight: 32
            implicitWidth: themeRow.implicitWidth + 20
            hoverEnabled: true
            onClicked: bar.toggleDarkMode()

            background: Rectangle {
                radius: 16
                color: themeBtn.hovered ? bar.hoverColor : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
            }

            contentItem: RowLayout {
                id: themeRow
                anchors.centerIn: parent
                spacing: 6
                Label {
                    text: bar.darkMode ? "☀" : "☾"
                    font.pixelSize: 13
                    color: bar.textColor
                }
                Label {
                    text: bar.darkMode ? "浅色" : "深色"
                    font.pixelSize: 12
                    color: bar.textColor
                }
            }
        }

        Rectangle {
            width: 1
            height: 18
            color: bar.dividerColor
            Layout.leftMargin: 4
            Layout.rightMargin: 4
        }

        // 最小化
        AbstractButton {
            id: minBtn
            implicitWidth: 36
            implicitHeight: 32
            hoverEnabled: true
            onClicked: bar.targetWindow.showMinimized()
            background: Rectangle {
                radius: 16
                color: minBtn.hovered ? bar.hoverColor : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            contentItem: Label {
                text: "─"
                font.pixelSize: 12
                color: bar.textColor
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        // 最大化 / 还原
        AbstractButton {
            id: maxBtn
            implicitWidth: 36
            implicitHeight: 32
            hoverEnabled: true
            onClicked: {
                if (bar.targetWindow.visibility === Window.Maximized) {
                    bar.targetWindow.showNormal()
                } else {
                    bar.targetWindow.showMaximized()
                }
            }
            background: Rectangle {
                radius: 16
                color: maxBtn.hovered ? bar.hoverColor : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            contentItem: Label {
                text: bar.targetWindow.visibility === Window.Maximized ? "❐" : "□"
                font.pixelSize: 13
                color: bar.textColor
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        // 关闭
        AbstractButton {
            id: closeBtn
            implicitWidth: 36
            implicitHeight: 32
            hoverEnabled: true
            onClicked: bar.targetWindow.close()
            background: Rectangle {
                radius: 16
                color: closeBtn.hovered ? "#D93025" : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
            }
            contentItem: Label {
                text: "✕"
                font.pixelSize: 13
                color: closeBtn.hovered ? "#FFFFFF" : bar.textColor
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
