import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: pad

    property string initialValue: ""
    property string valueText: initialValue
    property bool allowDot: true
    property var layerHost: null
    property var onDone: null

    signal confirmed(string value)

    onInitialValueChanged: valueText = initialValue

    spacing: 10

    function appendChar(ch) {
        if (valueText.length >= 24) return
        valueText = valueText + ch
    }

    function backspace() {
        if (valueText.length > 0) {
            valueText = valueText.slice(0, valueText.length - 1)
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 48
        radius: TqTheme.radiusMd
        color: TqTheme.surfaceAlt
        border.width: 1
        border.color: TqTheme.outline

        Text {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            text: pad.valueText.length > 0 ? pad.valueText : "0"
            font.family: TqTheme.monoFontFamily
            font.pixelSize: TqTheme.sp(20)
            font.weight: Font.DemiBold
            color: pad.valueText.length > 0 ? TqTheme.textPrimary : TqTheme.textMuted
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideLeft
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: 8
        rowSpacing: 8

        Repeater {
            model: ["1", "2", "3", "4", "5", "6", "7", "8", "9", pad.allowDot ? "." : "", "0", "⌫"]
            delegate: TqButton {
                required property string modelData
                Layout.fillWidth: true
                implicitHeight: Math.max(46, TqUiProfile.touchMinHeight + 4)
                text: modelData
                enabled: modelData.length > 0
                variant: modelData === "⌫" ? "ghost" : "tonal"
                font.family: TqTheme.monoFontFamily
                font.pixelSize: TqTheme.sp(16)
                onClicked: {
                    if (modelData === "⌫") pad.backspace()
                    else if (modelData.length > 0) pad.appendChar(modelData)
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        TqButton {
            Layout.fillWidth: true
            text: "清空"
            variant: "ghost"
            onClicked: pad.valueText = ""
        }

        TqButton {
            Layout.fillWidth: true
            text: "确认"
            variant: "primary"
            onClicked: {
                var result = pad.valueText
                pad.confirmed(result)
                if (pad.onDone) pad.onDone(result)
                if (pad.layerHost) pad.layerHost.pop()
            }
        }
    }
}
