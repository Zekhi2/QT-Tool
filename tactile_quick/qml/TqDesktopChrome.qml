import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import QtQuick.Window

Rectangle {
    id: bar

    required property Window targetWindow
    property string title: targetWindow ? targetWindow.title : ""
    property string modeTag: ""

    implicitHeight: 42
    color: TqTheme.surface

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: TqTheme.divider
    }

    Item {
        anchors.fill: parent

        DragHandler {
            target: null
            onActiveChanged: {
                if (active && bar.targetWindow) {
                    bar.targetWindow.startSystemMove()
                }
            }
        }

        TapHandler {
            onDoubleTapped: {
                if (!bar.targetWindow) return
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
        anchors.leftMargin: 14
        anchors.rightMargin: 6
        spacing: 6

        Rectangle {
            width: 8
            height: 8
            radius: 4
            color: TqTheme.accent
        }

        Text {
            text: bar.title
            font.family: TqTheme.fontFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: TqTheme.textPrimary
            Layout.leftMargin: 4
        }

        TqBadge {
            visible: bar.modeTag.length > 0
            text: bar.modeTag
            tone: "accent"
            implicitHeight: 20
        }

        Item { Layout.fillWidth: true }

        T.AbstractButton {
            id: themeBtn
            implicitWidth: 34
            implicitHeight: 30
            hoverEnabled: true
            onClicked: TqTheme.darkMode = !TqTheme.darkMode
            background: Rectangle {
                radius: TqTheme.radiusSm
                color: themeBtn.hovered ? TqTheme.surfaceHover : "transparent"
            }
            contentItem: Text {
                text: TqTheme.darkMode ? "☀" : "☾"
                font.family: TqTheme.fontFamily
                font.pixelSize: 14
                color: TqTheme.textPrimary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        Rectangle {
            width: 1
            height: 16
            color: TqTheme.divider
        }

        T.AbstractButton {
            id: minBtn
            implicitWidth: 34
            implicitHeight: 30
            hoverEnabled: true
            onClicked: bar.targetWindow.showMinimized()
            background: Rectangle {
                radius: TqTheme.radiusSm
                color: minBtn.hovered ? TqTheme.surfaceHover : "transparent"
            }
            contentItem: Text {
                text: "─"
                font.pixelSize: 11
                color: TqTheme.textPrimary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        T.AbstractButton {
            id: maxBtn
            implicitWidth: 34
            implicitHeight: 30
            hoverEnabled: true
            onClicked: {
                if (bar.targetWindow.visibility === Window.Maximized) {
                    bar.targetWindow.showNormal()
                } else {
                    bar.targetWindow.showMaximized()
                }
            }
            background: Rectangle {
                radius: TqTheme.radiusSm
                color: maxBtn.hovered ? TqTheme.surfaceHover : "transparent"
            }
            contentItem: Text {
                text: bar.targetWindow.visibility === Window.Maximized ? "❐" : "□"
                font.pixelSize: 12
                color: TqTheme.textPrimary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        T.AbstractButton {
            id: closeBtn
            implicitWidth: 34
            implicitHeight: 30
            hoverEnabled: true
            onClicked: bar.targetWindow.close()
            background: Rectangle {
                radius: TqTheme.radiusSm
                color: closeBtn.hovered ? TqTheme.danger : "transparent"
            }
            contentItem: Text {
                text: "✕"
                font.pixelSize: 12
                color: closeBtn.hovered ? TqTheme.accentText : TqTheme.textPrimary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
