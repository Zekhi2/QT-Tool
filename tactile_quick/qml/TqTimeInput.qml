import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

Rectangle {
    id: root

    property int hour: 8
    property int minute: 30

    signal timeUpdated(int hour, int minute)

    function pad2(n) {
        return (n < 10 ? "0" : "") + String(n)
    }

    function stepHour(delta) {
        hour = (hour + delta + 24) % 24
        timeUpdated(hour, minute)
    }

    function stepMinute(delta) {
        var total = hour * 60 + minute + delta
        total = (total % 1440 + 1440) % 1440
        hour = Math.floor(total / 60)
        minute = total % 60
        timeUpdated(hour, minute)
    }

    implicitHeight: Math.max(40, TqUiProfile.touchMinHeight + 2)
    implicitWidth: row.implicitWidth + 12
    radius: TqTheme.radiusMd
    color: TqTheme.surfaceAlt
    border.width: 1
    border.color: (hourInput.activeFocus || minInput.activeFocus) ? TqTheme.accent : TqTheme.outline

    Behavior on border.color { ColorAnimation { duration: TqMotion.fast } }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: 4
        spacing: 4

        TqIconButton {
            iconName: "minus"
            variant: "ghost"
            implicitWidth: 30
            implicitHeight: Math.max(28, TqUiProfile.touchMinHeight - 6)
            onClicked: root.stepMinute(-15)
        }

        T.TextField {
            id: hourInput
            implicitWidth: 36
            Layout.fillHeight: true
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            font.family: TqTheme.monoFontFamily
            font.pixelSize: TqTheme.sp(14)
            font.weight: Font.DemiBold
            color: TqTheme.textPrimary
            text: root.pad2(root.hour)
            selectionColor: TqTheme.selectionBg
            selectedTextColor: TqTheme.selectionText
            selectByMouse: !TqUiProfile.touchOnly
            validator: IntValidator { bottom: 0; top: 23 }
            background: null
            onEditingFinished: {
                var v = parseInt(text, 10)
                if (!isNaN(v)) {
                    root.hour = Math.max(0, Math.min(23, v))
                    root.timeUpdated(root.hour, root.minute)
                }
                text = root.pad2(root.hour)
            }
        }

        Text {
            text: ":"
            font.family: TqTheme.monoFontFamily
            font.pixelSize: TqTheme.sp(15)
            font.weight: Font.Bold
            color: TqTheme.textMuted
        }

        T.TextField {
            id: minInput
            implicitWidth: 36
            Layout.fillHeight: true
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            font.family: TqTheme.monoFontFamily
            font.pixelSize: TqTheme.sp(14)
            font.weight: Font.DemiBold
            color: TqTheme.textPrimary
            text: root.pad2(root.minute)
            selectionColor: TqTheme.selectionBg
            selectedTextColor: TqTheme.selectionText
            selectByMouse: !TqUiProfile.touchOnly
            validator: IntValidator { bottom: 0; top: 59 }
            background: null
            onEditingFinished: {
                var v = parseInt(text, 10)
                if (!isNaN(v)) {
                    root.minute = Math.max(0, Math.min(59, v))
                    root.timeUpdated(root.hour, root.minute)
                }
                text = root.pad2(root.minute)
            }
        }

        TqIconButton {
            iconName: "plus"
            variant: "ghost"
            implicitWidth: 30
            implicitHeight: Math.max(28, TqUiProfile.touchMinHeight - 6)
            onClicked: root.stepMinute(15)
        }
    }
}
