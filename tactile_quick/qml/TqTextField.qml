import QtQuick
import QtQuick.Templates as T

T.TextField {
    id: field

    hoverEnabled: TqUiProfile.hasHover
    implicitHeight: TqUiProfile.touchMinHeight
    implicitWidth: 200
    leftPadding: 12
    rightPadding: 12
    topPadding: 6
    bottomPadding: 6

    font.family: TqTheme.fontFamily
    font.pixelSize: TqTheme.sp(13)
    color: enabled ? TqTheme.textPrimary : TqTheme.textDisabled
    placeholderTextColor: TqTheme.textMuted
    selectionColor: TqTheme.selectionBg
    selectedTextColor: TqTheme.selectionText
    verticalAlignment: TextInput.AlignVCenter
    selectByMouse: !TqUiProfile.touchOnly

    background: Rectangle {
        radius: TqTheme.radiusMd
        color: field.activeFocus ? TqTheme.surface : TqTheme.surfaceAlt
        border.width: field.activeFocus ? 2 : 1
        border.color: field.activeFocus ? TqTheme.accent : TqTheme.outline

        Behavior on border.color {
            ColorAnimation { duration: TqTheme.animFast }
        }
    }
}
