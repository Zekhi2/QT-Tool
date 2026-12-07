import QtQuick

Item {
    id: root

    property real value: 0
    property int decimals: 1
    property string prefix: ""
    property string suffix: ""
    property int duration: TqMotion.normal
    property bool rollingDigits: true
    property alias font: metricText.font
    property color color: TqTheme.textPrimary

    readonly property string text: prefix + Number(value).toFixed(decimals) + suffix
    property real _prevValue: value
    property int _rollDir: 1

    onValueChanged: {
        _rollDir = value >= _prevValue ? 1 : -1
        _prevValue = value
    }

    implicitWidth: charRow.implicitWidth
    implicitHeight: metricText.implicitHeight

    Text {
        id: metricText
        visible: false
        text: root.text
        font.family: TqTheme.monoFontFamily
        font.weight: Font.Bold
        font.pixelSize: TqTheme.sp(18)
    }

    Text {
        id: charMetric
        visible: false
        text: "0"
        font: root.font
    }

    Row {
        id: charRow
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Repeater {
            model: root.text.length
            delegate: Item {
                id: slot
                required property int index
                readonly property string targetChar: index < root.text.length ? root.text.charAt(index) : ""
                property string currentChar: targetChar
                property string outgoingChar: targetChar
                property real animProgress: 1.0
                property int dir: 1

                function isDigit(c) {
                    return c.length === 1 && c >= "0" && c <= "9"
                }

                width: glyphMeasure.implicitWidth
                height: charMetric.implicitHeight
                clip: true

                Text {
                    id: glyphMeasure
                    visible: false
                    text: slot.currentChar
                    font: root.font
                }

                onTargetCharChanged: {
                    if (targetChar === currentChar) return
                    var animate = !TqMotion.reduceAnimations
                                  && root.rollingDigits
                                  && isDigit(targetChar)
                                  && isDigit(currentChar)
                    outgoingChar = currentChar
                    currentChar = targetChar
                    if (!animate) {
                        rollAnim.stop()
                        animProgress = 1.0
                        return
                    }
                    dir = root._rollDir
                    rollAnim.stop()
                    animProgress = 0.0
                    rollAnim.restart()
                }

                NumberAnimation {
                    id: rollAnim
                    target: slot
                    property: "animProgress"
                    from: 0.0
                    to: 1.0
                    duration: root.duration
                    easing.type: Easing.OutCubic
                }

                Text {
                    id: outText
                    visible: slot.animProgress < 0.999
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -slot.dir * slot.height * slot.animProgress
                    opacity: 1.0 - slot.animProgress
                    text: slot.outgoingChar
                    font: root.font
                    color: root.color
                }

                Text {
                    id: inText
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: slot.dir * slot.height * (1.0 - slot.animProgress)
                    opacity: slot.animProgress < 0.999 ? slot.animProgress : 1.0
                    text: slot.currentChar
                    font: root.font
                    color: root.color
                }
            }
        }
    }
}
