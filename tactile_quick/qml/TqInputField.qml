import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    property string label: ""
    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property string errorText: ""
    property bool monospace: false
    property real _shakeX: 0

    signal textEdited(string text)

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
        font.pixelSize: 12
        font.weight: Font.Medium
        color: root.errorText.length > 0 ? TqTheme.danger : TqTheme.textMuted
        Behavior on color { ColorAnimation { duration: TqMotion.fast } }
    }

    TqTextField {
        id: field
        Layout.fillWidth: true
        font.family: root.monospace ? TqTheme.monoFontFamily : TqTheme.fontFamily
        transform: Translate { x: root._shakeX }
        onTextEdited: root.textEdited(text)
    }

    Text {
        visible: root.errorText.length > 0
        text: root.errorText
        font.family: TqTheme.fontFamily
        font.pixelSize: 12
        color: TqTheme.danger
        elide: Text.ElideRight
        Layout.fillWidth: true
    }
}
