import QtQuick
import QtQuick.Templates as T

T.AbstractButton {
    id: fab

    property string glyph: "+"
    property string variant: "primary" // "primary" | "tonal"

    hoverEnabled: TqUiProfile.hasHover
    implicitWidth: TqUiProfile.embedded ? 54 : 48
    implicitHeight: TqUiProfile.embedded ? 54 : 48

    scale: (down && enabled) ? 0.93 : 1.0
    Behavior on scale { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }

    onPressed: fabRipple.trigger(pressX, pressY)
    onReleased: fabRipple.release()
    onCanceled: fabRipple.release()

    background: Rectangle {
        radius: width * 0.5
        color: {
            if (!fab.enabled) return TqTheme.surfaceAlt
            if (fab.variant === "tonal") {
                if (fab.down) return TqTheme.surfacePressed
                if (fab.hovered && TqUiProfile.hasHover) return TqTheme.surfaceHover
                return TqTheme.surface
            }
            if (fab.down) return TqTheme.accentPressed
            if (fab.hovered && TqUiProfile.hasHover) return TqTheme.accentHover
            return TqTheme.accent
        }
        border.width: fab.variant === "tonal" ? 1 : 0
        border.color: TqTheme.outline

        Behavior on color { ColorAnimation { duration: TqMotion.fast } }

        TqRipple {
            id: fabRipple
            anchors.fill: parent
            circular: true
        }
    }

    contentItem: Text {
        text: fab.glyph
        font.family: TqTheme.fontFamily
        font.pixelSize: 20
        font.weight: Font.Medium
        color: fab.variant === "tonal" ? TqTheme.textPrimary : TqTheme.accentText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
