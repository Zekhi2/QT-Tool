import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

Rectangle {
    id: root

    property alias text: input.text
    property alias placeholderText: input.placeholderText
    signal textEdited(string text)
    signal submitted()

    implicitHeight: Math.max(38, TqUiProfile.touchMinHeight)
    implicitWidth: 220
    radius: height / 2
    color: input.activeFocus ? TqTheme.surface : TqTheme.surfaceAlt
    border.width: input.activeFocus ? 2 : 1
    border.color: input.activeFocus ? TqTheme.accent : TqTheme.outline

    Behavior on border.color { ColorAnimation { duration: TqMotion.fast } }
    Behavior on color { ColorAnimation { duration: TqMotion.fast } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 8
        spacing: 6

        Text {
            text: "⌕"
            font.family: TqTheme.fontFamily
            font.pixelSize: 15
            color: input.activeFocus ? TqTheme.accent : TqTheme.textMuted
            Behavior on color { ColorAnimation { duration: TqMotion.fast } }
        }

        T.TextField {
            id: input
            Layout.fillWidth: true
            Layout.fillHeight: true
            hoverEnabled: TqUiProfile.hasHover
            font.family: TqTheme.fontFamily
            font.pixelSize: 13
            color: TqTheme.textPrimary
            placeholderTextColor: TqTheme.textMuted
            selectionColor: TqTheme.accentSoft
            selectedTextColor: TqTheme.textPrimary
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: !TqUiProfile.touchOnly
            background: null

            onTextEdited: root.textEdited(text)
            onAccepted: root.submitted()
            Keys.onEscapePressed: {
                if (text.length > 0) {
                    text = ""
                    root.textEdited("")
                }
            }
        }

        T.AbstractButton {
            id: clearBtn
            implicitWidth: 26
            implicitHeight: 26
            visible: opacity > 0.01
            opacity: input.text.length > 0 ? 1.0 : 0.0
            scale: input.text.length > 0 ? 1.0 : 0.7
            hoverEnabled: TqUiProfile.hasHover

            Behavior on opacity { NumberAnimation { duration: TqMotion.fast } }
            Behavior on scale { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }

            onClicked: {
                input.text = ""
                root.textEdited("")
                input.forceActiveFocus()
            }

            background: Rectangle {
                radius: 13
                color: clearBtn.down
                       ? TqTheme.surfacePressed
                       : ((clearBtn.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent")
            }

            contentItem: Text {
                text: "✕"
                font.family: TqTheme.fontFamily
                font.pixelSize: 12
                color: TqTheme.textMuted
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }
}
