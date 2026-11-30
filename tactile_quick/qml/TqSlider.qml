import QtQuick
import QtQuick.Templates as T

T.Slider {
    id: control

    hoverEnabled: TqUiProfile.hasHover
    implicitWidth: 180
    implicitHeight: TqUiProfile.touchMinHeight
    leftPadding: 8
    rightPadding: 8

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        implicitWidth: 164
        implicitHeight: 6
        width: control.availableWidth
        height: implicitHeight
        radius: 3
        color: TqTheme.surfaceAlt

        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            radius: 3
            color: control.enabled ? TqTheme.accent : TqTheme.textDisabled
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        implicitWidth: TqUiProfile.embedded ? 22 : 18
        implicitHeight: TqUiProfile.embedded ? 22 : 18
        radius: width / 2
        color: control.enabled ? TqTheme.accentText : TqTheme.surfaceAlt
        border.width: 2
        border.color: control.enabled ? TqTheme.accent : TqTheme.outline
        scale: control.pressed ? 1.18 : ((control.hovered && TqUiProfile.hasHover) ? 1.08 : 1.0)

        Behavior on scale {
            NumberAnimation { duration: TqTheme.animFast; easing.type: Easing.OutCubic }
        }
    }
}
