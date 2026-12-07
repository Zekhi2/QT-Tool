import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

T.AbstractButton {
    id: control

    property string glyph: "•"
    property string iconName: ""
    property real iconMorphProgress: 0.0
    property real iconCrossProgress: 0.0
    // "ghost" | "tonal" | "primary" | "danger"
    property string variant: "ghost"
    readonly property bool isIconOnly: text.length === 0

    Accessible.role: Accessible.Button
    Accessible.name: text.length > 0 ? text : (iconName.length > 0 ? iconName : glyph)

    hoverEnabled: TqUiProfile.hasHover
    implicitWidth: isIconOnly ? TqUiProfile.touchIconSize : Math.max(72, tileCol.implicitWidth + 20)
    implicitHeight: isIconOnly ? TqUiProfile.touchIconSize : Math.max(58, tileCol.implicitHeight + 16)

    scale: (down && enabled) ? 0.93 : 1.0
    Behavior on scale { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }

    Keys.onPressed: TqOverlayManager.markKeyboardNav()
    onPressed: {
        TqOverlayManager.markPointerNav()
        ripple.trigger(pressX, pressY)
    }
    onReleased: ripple.release()
    onCanceled: ripple.release()

    background: Rectangle {
        radius: control.isIconOnly ? width * 0.5 : TqTheme.radiusMd
        color: {
            if (!control.enabled) return control.variant === "ghost" ? "transparent" : TqTheme.surfaceAlt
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
            if (control.variant === "tonal") {
                if (control.down) return TqTheme.surfacePressed
                if (control.hovered && TqUiProfile.hasHover) return TqTheme.surfaceHover
                return TqTheme.surfaceAlt
            }
            if (control.down) return TqTheme.surfacePressed
            if (control.hovered && TqUiProfile.hasHover) return TqTheme.surfaceHover
            return "transparent"
        }
        border.width: control.variant === "tonal" ? 1 : 0
        border.color: TqTheme.outline

        Behavior on color { ColorAnimation { duration: TqMotion.fast } }

        TqRipple {
            id: ripple
            anchors.fill: parent
            circular: control.isIconOnly
        }

        TqFocusRing {
            target: control
            ringRadius: control.isIconOnly ? (width * 0.5 + 3) : (TqTheme.radiusMd + 3)
        }
    }

    contentItem: Item {
        TqIcon {
            visible: control.isIconOnly && control.iconName.length > 0
            anchors.centerIn: parent
            name: control.iconName
            size: TqTheme.sp(18)
            morphProgress: control.iconMorphProgress
            crossProgress: control.iconCrossProgress
            color: {
                if (!control.enabled) return TqTheme.textDisabled
                if (control.variant === "primary" || control.variant === "danger") return TqTheme.accentText
                return TqTheme.textPrimary
            }
        }

        Text {
            visible: control.isIconOnly && control.iconName.length === 0
            anchors.centerIn: parent
            text: control.glyph
            font.family: TqTheme.fontFamily
            font.pixelSize: TqTheme.sp(15)
            color: {
                if (!control.enabled) return TqTheme.textDisabled
                if (control.variant === "primary" || control.variant === "danger") return TqTheme.accentText
                return TqTheme.textPrimary
            }
        }

        ColumnLayout {
            id: tileCol
            visible: !control.isIconOnly
            anchors.centerIn: parent
            spacing: 4

            TqIcon {
                visible: control.iconName.length > 0
                Layout.alignment: Qt.AlignHCenter
                name: control.iconName
                size: TqTheme.sp(19)
                morphProgress: control.iconMorphProgress
                crossProgress: control.iconCrossProgress
                color: {
                    if (!control.enabled) return TqTheme.textDisabled
                    if (control.variant === "primary" || control.variant === "danger") return TqTheme.accentText
                    return TqTheme.accent
                }
            }

            Text {
                visible: control.iconName.length === 0
                Layout.alignment: Qt.AlignHCenter
                text: control.glyph
                font.family: TqTheme.fontFamily
                font.pixelSize: TqTheme.sp(17)
                color: {
                    if (!control.enabled) return TqTheme.textDisabled
                    if (control.variant === "primary" || control.variant === "danger") return TqTheme.accentText
                    return TqTheme.accent
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: control.text
                font.family: TqTheme.fontFamily
                font.pixelSize: TqTheme.sp(12)
                font.weight: Font.Medium
                color: {
                    if (!control.enabled) return TqTheme.textDisabled
                    if (control.variant === "primary" || control.variant === "danger") return TqTheme.accentText
                    return TqTheme.textPrimary
                }
            }
        }
    }
}
