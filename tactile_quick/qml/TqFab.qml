import QtQuick
import QtQuick.Templates as T

T.AbstractButton {
    id: fab

    property string glyph: "+"
    property string iconName: ""
    property string variant: "primary" // "primary" | "tonal"
    readonly property string effectiveIconName: iconName.length > 0 ? iconName : (glyph === "+" ? "plus" : "")

    Accessible.role: Accessible.Button
    Accessible.name: effectiveIconName.length > 0 ? effectiveIconName : glyph

    hoverEnabled: TqUiProfile.hasHover
    implicitWidth: TqUiProfile.embedded ? 54 : 48
    implicitHeight: TqUiProfile.embedded ? 54 : 48

    scale: (down && enabled) ? 0.93 : 1.0
    Behavior on scale { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }

    Keys.onPressed: TqOverlayManager.markKeyboardNav()
    onPressed: {
        TqOverlayManager.markPointerNav()
        fabRipple.trigger(pressX, pressY)
    }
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

        TqElevation {
            level: fab.enabled ? "md" : "none"
        }

        TqRipple {
            id: fabRipple
            anchors.fill: parent
            circular: true
        }

        TqFocusRing {
            target: fab
            ringRadius: width * 0.5 + 3
        }
    }

    contentItem: Item {
        TqIcon {
            visible: fab.effectiveIconName.length > 0
            anchors.centerIn: parent
            name: fab.effectiveIconName
            size: TqTheme.sp(22)
            color: fab.variant === "tonal" ? TqTheme.textPrimary : TqTheme.accentText
        }

        Text {
            visible: fab.effectiveIconName.length === 0
            anchors.centerIn: parent
            text: fab.glyph
            font.family: TqTheme.fontFamily
            font.pixelSize: TqTheme.sp(20)
            font.weight: Font.Medium
            color: fab.variant === "tonal" ? TqTheme.textPrimary : TqTheme.accentText
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
