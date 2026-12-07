import QtQuick
import QtQuick.Templates as T

T.Button {
    id: control

    // "primary" | "tonal" | "ghost" | "danger"
    property string variant: "tonal"
    property bool compact: false

    Accessible.role: Accessible.Button
    Accessible.name: text

    hoverEnabled: TqUiProfile.hasHover
    implicitHeight: compact ? Math.max(28, TqUiProfile.touchMinHeight - 6) : TqUiProfile.touchMinHeight
    implicitWidth: Math.max(compact ? 60 : 80, contentItem.implicitWidth + leftPadding + rightPadding)
    leftPadding: compact ? 12 : 16
    rightPadding: compact ? 12 : 16
    topPadding: 4
    bottomPadding: 4

    font.family: TqTheme.fontFamily
    font.pixelSize: compact ? TqTheme.sp(12) : TqTheme.sp(13)
    font.weight: Font.Medium

    scale: (down && enabled) ? 0.98 : 1.0
    Behavior on scale {
        NumberAnimation { duration: TqTheme.animFast; easing.type: Easing.OutCubic }
    }

    Keys.onPressed: TqOverlayManager.markKeyboardNav()
    onPressed: {
        TqOverlayManager.markPointerNav()
        ripple.trigger(pressX, pressY)
    }
    onReleased: ripple.release()
    onCanceled: ripple.release()

    background: Rectangle {
        radius: TqTheme.radiusMd
        color: {
            if (!control.enabled) {
                return control.variant === "ghost" ? "transparent" : TqTheme.surfaceAlt
            }
            if (control.variant === "primary") {
                if (control.down) return TqTheme.accentPressed
                if (control.hovered && TqUiProfile.hasHover) return TqTheme.accentHover
                return TqTheme.accent
            }
            if (control.variant === "danger") {
                if (control.down) return TqTheme.dangerPressed
                if (control.hovered && TqUiProfile.hasHover) return TqTheme.dangerHover
                return TqTheme.danger
            }
            if (control.variant === "ghost") {
                if (control.down) return TqTheme.surfacePressed
                if (control.hovered && TqUiProfile.hasHover) return TqTheme.surfaceHover
                return "transparent"
            }
            // tonal
            if (control.down) return TqTheme.surfacePressed
            if (control.hovered && TqUiProfile.hasHover) return TqTheme.surfaceHover
            return TqTheme.surfaceAlt
        }
        border.width: control.variant === "tonal" ? 1 : 0
        border.color: TqTheme.outline

        Behavior on color {
            ColorAnimation { duration: TqTheme.animFast }
        }

        TqRipple {
            id: ripple
            anchors.fill: parent
        }

        TqFocusRing {
            target: control
        }
    }

    contentItem: Text {
        text: control.text
        font: control.font
        color: {
            if (!control.enabled) return TqTheme.textDisabled
            if (control.variant === "primary" || control.variant === "danger") return TqTheme.accentText
            return TqTheme.textPrimary
        }
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
