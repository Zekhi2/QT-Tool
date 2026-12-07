import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    property string label: ""
    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property string errorText: ""
    property bool revealed: false
    property real _shakeX: 0

    signal textEdited(string text)
    signal submitted()

    function shake() {
        if (TqMotion.reduceAnimations) return
        shakeAnim.restart()
    }

    spacing: 4

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: root; property: "_shakeX"; to: -6; duration: 45; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "_shakeX"; to: 6; duration: 55; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "_shakeX"; to: -4; duration: 50; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "_shakeX"; to: 4; duration: 45; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "_shakeX"; to: 0; duration: 45; easing.type: Easing.OutCubic }
    }

    Text {
        visible: root.label.length > 0
        text: root.label
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(12)
        font.weight: Font.Medium
        color: root.errorText.length > 0 ? TqTheme.danger : TqTheme.textMuted
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        transform: Translate { x: root._shakeX }

        TqTextField {
            id: field
            Layout.fillWidth: true
            echoMode: root.revealed ? TextInput.Normal : TextInput.Password
            onTextEdited: root.textEdited(text)
            onAccepted: root.submitted()
        }

        TqIconButton {
            iconName: "eye"
            iconCrossProgress: root.revealed ? 0.0 : 1.0
            variant: "tonal"
            onClicked: root.revealed = !root.revealed
        }
    }

    Text {
        visible: root.errorText.length > 0
        text: root.errorText
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(12)
        color: TqTheme.danger
        elide: Text.ElideRight
        Layout.fillWidth: true
    }
}
