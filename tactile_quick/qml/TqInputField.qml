import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    property string label: ""
    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property string errorText: ""
    property bool monospace: false
    property bool floatingLabel: true
    property color labelBackground: field.activeFocus ? TqTheme.surface : TqTheme.surfaceAlt
    property real _shakeX: 0

    readonly property bool isFloated: field.activeFocus
                                      || field.text.length > 0
                                      || field.placeholderText.length > 0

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
        visible: !root.floatingLabel && root.label.length > 0
        text: root.label
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(12)
        font.weight: Font.Medium
        color: root.errorText.length > 0 ? TqTheme.danger : TqTheme.textMuted
        Behavior on color { ColorAnimation { duration: TqMotion.fast } }
    }

    Item {
        Layout.fillWidth: true
        Layout.topMargin: (root.floatingLabel && root.label.length > 0) ? 7 : 0
        implicitWidth: field.implicitWidth
        implicitHeight: field.implicitHeight
        transform: Translate { x: root._shakeX }

        TqTextField {
            id: field
            anchors.fill: parent
            font.family: root.monospace ? TqTheme.monoFontFamily : TqTheme.fontFamily
            onTextEdited: root.textEdited(text)
        }

        Rectangle {
            visible: root.floatingLabel && root.label.length > 0
            x: 10
            y: root.isFloated
               ? -Math.round(height * 0.5)
               : Math.round((field.height - height) * 0.5)
            width: floatLbl.implicitWidth + 8
            height: floatLbl.implicitHeight + 2
            radius: 3
            color: root.isFloated ? root.labelBackground : "transparent"

            Behavior on y { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: TqMotion.fast } }

            Text {
                id: floatLbl
                anchors.centerIn: parent
                text: root.label
                font.family: TqTheme.fontFamily
                font.pixelSize: root.isFloated ? TqTheme.sp(11) : TqTheme.sp(13)
                font.weight: root.isFloated ? Font.Medium : Font.Normal
                color: {
                    if (root.errorText.length > 0) return TqTheme.danger
                    if (field.activeFocus) return TqTheme.accent
                    return TqTheme.textMuted
                }

                Behavior on font.pixelSize { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: TqMotion.fast } }
            }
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
