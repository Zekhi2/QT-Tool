import QtQuick
import QtQuick.Templates as T

T.CheckBox {
    id: control

    Accessible.role: Accessible.CheckBox
    Accessible.name: text
    Accessible.checked: checked

    hoverEnabled: TqUiProfile.hasHover
    implicitHeight: TqUiProfile.touchMinHeight
    implicitWidth: indicator.implicitWidth + (text.length > 0 ? contentItem.implicitWidth + spacing : 0)
    spacing: 8

    font.family: TqTheme.fontFamily
    font.pixelSize: TqTheme.sp(13)

    Keys.onPressed: TqOverlayManager.markKeyboardNav()
    onPressed: TqOverlayManager.markPointerNav()

    indicator: Rectangle {
        implicitWidth: 20
        implicitHeight: 20
        x: control.leftPadding
        y: (control.height - height) / 2
        radius: 5
        color: {
            if (!control.enabled) return TqTheme.surfaceAlt
            if (control.checked) return TqTheme.accent
            return (control.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : TqTheme.surfaceAlt
        }
        border.width: control.checked ? 0 : 1.5
        border.color: control.checked ? TqTheme.accent : TqTheme.outline
        scale: control.down ? 0.90 : 1.0

        Behavior on color { ColorAnimation { duration: TqTheme.animFast } }
        Behavior on scale { NumberAnimation { duration: TqTheme.animFast; easing.type: Easing.OutCubic } }

        TqIcon {
            anchors.centerIn: parent
            name: "check"
            size: 13
            strokeWidth: 2.4
            color: TqTheme.accentText
            opacity: control.checked ? 1.0 : 0.0
            scale: control.checked ? 1.0 : 0.5

            Behavior on opacity { NumberAnimation { duration: TqTheme.animFast } }
            Behavior on scale { NumberAnimation { duration: TqTheme.animNormal; easing.type: Easing.OutBack } }
        }

        TqFocusRing {
            target: control
            ringRadius: 8
        }
    }

    contentItem: Text {
        text: control.text
        font: control.font
        color: control.enabled ? TqTheme.textPrimary : TqTheme.textDisabled
        verticalAlignment: Text.AlignVCenter
        leftPadding: control.indicator.width + control.spacing
    }
}
