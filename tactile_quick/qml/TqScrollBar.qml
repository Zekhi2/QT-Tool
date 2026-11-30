import QtQuick
import QtQuick.Templates as T

T.ScrollBar {
    id: control

    hoverEnabled: TqUiProfile.hasHover
    policy: T.ScrollBar.AsNeeded
    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                             implicitContentHeight + topPadding + bottomPadding)
    padding: 2

    contentItem: Rectangle {
        implicitWidth: (control.pressed || (control.hovered && TqUiProfile.hasHover)) ? 7 : 4
        implicitHeight: (control.pressed || (control.hovered && TqUiProfile.hasHover)) ? 7 : 4
        radius: Math.min(width, height) * 0.5
        color: control.pressed ? TqTheme.accent : TqTheme.textMuted
        opacity: (control.active || control.pressed || (control.hovered && TqUiProfile.hasHover)) ? 0.65 : 0.0

        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on implicitWidth { NumberAnimation { duration: 100 } }
    }
}
