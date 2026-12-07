import QtQuick
import QtQuick.Templates as T

T.RadioButton {
    id: control

    Accessible.role: Accessible.RadioButton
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
        radius: 10
        color: (control.hovered && TqUiProfile.hasHover && !control.checked)
               ? TqTheme.surfaceHover
               : TqTheme.surface
        border.width: 2
        border.color: {
            if (!control.enabled) return TqTheme.textDisabled
            return control.checked ? TqTheme.accent : TqTheme.outline
        }
        scale: control.down ? 0.90 : 1.0

        Behavior on border.color { ColorAnimation { duration: TqMotion.fast } }
        Behavior on scale { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.centerIn: parent
            width: 10
            height: 10
            radius: 5
            color: control.enabled ? TqTheme.accent : TqTheme.textDisabled
            scale: control.checked ? 1.0 : 0.0
            opacity: control.checked ? 1.0 : 0.0

            Behavior on scale { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutBack } }
            Behavior on opacity { NumberAnimation { duration: TqMotion.fast } }
        }

        TqFocusRing {
            target: control
            ringRadius: 13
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
