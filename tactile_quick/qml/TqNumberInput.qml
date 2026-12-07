import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

ColumnLayout {
    id: root

    property string label: ""
    property real value: 0
    property real minValue: 0
    property real maxValue: 100
    property real step: 1
    property int decimals: 0
    property string unit: ""

    signal valueEdited(real value)

    function clampAndRound(v) {
        var clamped = Math.max(minValue, Math.min(maxValue, v))
        var factor = Math.pow(10, decimals)
        return Math.round(clamped * factor) / factor
    }

    function applyValue(v) {
        var next = clampAndRound(v)
        if (next !== value) {
            value = next
        }
        valueEdited(value)
    }

    spacing: 4

    Text {
        visible: root.label.length > 0
        text: root.label
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(12)
        font.weight: Font.Medium
        color: TqTheme.textMuted
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: TqUiProfile.touchMinHeight
        radius: TqTheme.radiusMd
        color: TqTheme.surfaceAlt
        border.width: numInput.activeFocus ? 2 : 1
        border.color: numInput.activeFocus ? TqTheme.accent : TqTheme.outline

        Behavior on border.color { ColorAnimation { duration: TqMotion.fast } }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 3
            spacing: 4

            TqIconButton {
                iconName: "minus"
                variant: "ghost"
                implicitWidth: 32
                implicitHeight: Math.max(28, TqUiProfile.touchMinHeight - 6)
                enabled: root.enabled && root.value > root.minValue
                onClicked: root.applyValue(root.value - root.step)
            }

            T.TextField {
                id: numInput
                Layout.fillWidth: true
                Layout.fillHeight: true
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                font.family: TqTheme.monoFontFamily
                font.pixelSize: TqTheme.sp(13)
                font.weight: Font.Medium
                color: root.enabled ? TqTheme.textPrimary : TqTheme.textDisabled
                text: Number(root.value).toFixed(root.decimals)
                selectionColor: TqTheme.selectionBg
                selectedTextColor: TqTheme.selectionText
                background: null
                selectByMouse: !TqUiProfile.touchOnly
                onEditingFinished: {
                    var parsed = parseFloat(text)
                    if (!isNaN(parsed)) {
                        root.applyValue(parsed)
                    }
                    text = Number(root.value).toFixed(root.decimals)
                }
            }

            Text {
                visible: root.unit.length > 0
                text: root.unit
                font.family: TqTheme.monoFontFamily
                font.pixelSize: TqTheme.sp(12)
                color: TqTheme.textMuted
                Layout.rightMargin: 2
            }

            TqIconButton {
                iconName: "plus"
                variant: "ghost"
                implicitWidth: 32
                implicitHeight: Math.max(28, TqUiProfile.touchMinHeight - 6)
                enabled: root.enabled && root.value < root.maxValue
                onClicked: root.applyValue(root.value + root.step)
            }
        }
    }
}
