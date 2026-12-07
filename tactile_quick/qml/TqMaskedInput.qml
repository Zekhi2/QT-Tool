import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

ColumnLayout {
    id: root

    // "ipv4" | "mac" | "date" | "time" | "custom"
    property string preset: "ipv4"
    property string customMask: ""
    property string label: ""
    property alias text: field.text
    property alias placeholderText: field.placeholderText
    property string errorText: ""
    property bool floatingLabel: true
    property color labelBackground: field.activeFocus ? TqTheme.surface : TqTheme.surfaceAlt
    property real _shakeX: 0

    readonly property bool valid: validateText(field.text)
    readonly property bool isFloated: field.activeFocus
                                      || field.text.length > 0
                                      || field.placeholderText.length > 0
                                      || effectiveMask.length > 0
    readonly property string effectiveMask: {
        if (preset === "mac") return ">HH:HH:HH:HH:HH:HH;_"
        if (preset === "date") return "9999-99-99;_"
        if (preset === "time") return "99:99;_"
        if (preset === "custom") return customMask
        return ""
    }

    signal valueEdited(string text)
    signal submitted()

    function shake() {
        if (TqMotion.reduceAnimations) return
        shakeAnim.restart()
    }

    function validateText(val) {
        var s = val ? val.trim() : ""
        if (s.length === 0) return false
        if (preset === "ipv4") {
            var m = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/.exec(s)
            if (!m) return false
            for (var i = 1; i <= 4; ++i) {
                var n = parseInt(m[i], 10)
                if (n < 0 || n > 255) return false
            }
            return true
        }
        if (preset === "mac") {
            return /^([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}$/.test(s)
        }
        if (preset === "date") {
            return /^\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])$/.test(s)
        }
        if (preset === "time") {
            return /^([01]\d|2[0-3]):[0-5]\d$/.test(s)
        }
        return effectiveMask.length > 0 ? field.acceptableInput : s.length > 0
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
    }

    Item {
        Layout.fillWidth: true
        Layout.topMargin: (root.floatingLabel && root.label.length > 0) ? 7 : 0
        implicitWidth: 220
        implicitHeight: TqUiProfile.touchMinHeight
        transform: Translate { x: root._shakeX }

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: TqTheme.radiusMd
            color: field.activeFocus ? TqTheme.surface : TqTheme.surfaceAlt
            border.width: field.activeFocus ? 2 : 1
            border.color: {
                if (root.errorText.length > 0) return TqTheme.danger
                if (field.activeFocus) return TqTheme.accent
                return TqTheme.outline
            }

            Behavior on border.color { ColorAnimation { duration: TqMotion.fast } }
            Behavior on color { ColorAnimation { duration: TqMotion.fast } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 6

                T.TextField {
                    id: field
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    hoverEnabled: TqUiProfile.hasHover
                    font.family: TqTheme.monoFontFamily
                    font.pixelSize: TqTheme.sp(13)
                    color: root.enabled ? TqTheme.textPrimary : TqTheme.textDisabled
                    placeholderTextColor: TqTheme.textMuted
                    selectionColor: TqTheme.selectionBg
                    selectedTextColor: TqTheme.selectionText
                    verticalAlignment: TextInput.AlignVCenter
                    selectByMouse: !TqUiProfile.touchOnly
                    inputMask: root.effectiveMask
                    validator: root.preset === "ipv4" ? ipv4Chars : null
                    background: null

                    RegularExpressionValidator {
                        id: ipv4Chars
                        regularExpression: /^[0-9.]*$/
                    }

                    onTextEdited: root.valueEdited(text)
                    onAccepted: root.submitted()
                }

                TqIcon {
                    visible: field.text.length > 0
                    name: root.valid ? "check" : "warn"
                    size: TqTheme.sp(15)
                    color: root.valid ? TqTheme.ok : (root.errorText.length > 0 ? TqTheme.danger : TqTheme.warn)
                }
            }
        }

        Rectangle {
            visible: root.floatingLabel && root.label.length > 0
            x: 10
            y: root.isFloated ? -Math.round(height * 0.5) : Math.round((frame.height - height) * 0.5)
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
