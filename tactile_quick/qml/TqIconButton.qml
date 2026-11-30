import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

T.AbstractButton {
    id: control

    property string glyph: "•"
    // "ghost" | "tonal" | "primary" | "danger"
    property string variant: "ghost"
    readonly property bool isIconOnly: text.length === 0

    hoverEnabled: TqUiProfile.hasHover
    implicitWidth: isIconOnly ? TqUiProfile.touchIconSize : Math.max(72, tileCol.implicitWidth + 20)
    implicitHeight: isIconOnly ? TqUiProfile.touchIconSize : Math.max(58, tileCol.implicitHeight + 16)

    scale: (down && enabled) ? 0.93 : 1.0
    Behavior on scale { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }

    onPressed: ripple.trigger(pressX, pressY)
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
    }

    contentItem: Item {
        Text {
            visible: control.isIconOnly
            anchors.centerIn: parent
            text: control.glyph
            font.family: TqTheme.fontFamily
            font.pixelSize: 15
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

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: control.glyph
                font.family: TqTheme.fontFamily
                font.pixelSize: 17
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
                font.pixelSize: 12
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
