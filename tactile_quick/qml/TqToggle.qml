import QtQuick
import QtQuick.Templates as T

T.Switch {
    id: toggle

    hoverEnabled: TqUiProfile.hasHover
    implicitHeight: TqUiProfile.touchMinHeight
    implicitWidth: indicator.implicitWidth + (text.length > 0 ? contentItem.implicitWidth + spacing : 0)
    spacing: 10

    font.family: TqTheme.fontFamily
    font.pixelSize: 13

    indicator: Rectangle {
        implicitWidth: 46
        implicitHeight: 26
        x: toggle.leftPadding
        y: (toggle.height - height) / 2
        radius: height / 2
        color: {
            if (!toggle.enabled) return TqTheme.surfaceAlt
            return toggle.checked ? TqTheme.accent : TqTheme.surfaceAlt
        }
        border.width: toggle.checked ? 0 : 1
        border.color: TqTheme.outline

        Behavior on color {
            ColorAnimation { duration: TqTheme.animFast }
        }

        Rectangle {
            width: toggle.down ? 24 : 20
            height: 20
            radius: 10
            y: 3
            x: toggle.checked ? parent.width - width - 3 : 3
            color: toggle.checked ? TqTheme.accentText : (toggle.enabled ? TqTheme.textMuted : TqTheme.textDisabled)

            Behavior on width {
                NumberAnimation { duration: TqTheme.animFast; easing.type: Easing.OutCubic }
            }
            Behavior on x {
                NumberAnimation { duration: TqTheme.animNormal; easing.type: Easing.OutCubic }
            }
        }
    }

    contentItem: Text {
        text: toggle.text
        font: toggle.font
        color: toggle.enabled ? TqTheme.textPrimary : TqTheme.textDisabled
        verticalAlignment: Text.AlignVCenter
        leftPadding: toggle.indicator.width + toggle.spacing
    }
}
