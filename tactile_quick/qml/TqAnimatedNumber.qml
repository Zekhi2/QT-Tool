import QtQuick

Text {
    id: root

    property real value: 0
    property real displayValue: value
    property int decimals: 1
    property string prefix: ""
    property string suffix: ""
    property int duration: 220

    Behavior on displayValue {
        NumberAnimation {
            duration: root.duration
            easing.type: Easing.OutCubic
        }
    }

    text: prefix + Number(displayValue).toFixed(decimals) + suffix
    font.family: TqTheme.monoFontFamily
    font.weight: Font.Bold
    color: TqTheme.textPrimary
}
