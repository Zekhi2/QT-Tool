import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

T.AbstractButton {
    id: nav

    property string glyph: ""
    property string iconName: ""
    property bool active: false
    property int badgeCount: 0
    property string badgeTone: "danger"

    Accessible.role: Accessible.Button
    Accessible.name: text

    hoverEnabled: TqUiProfile.hasHover
    implicitHeight: Math.max(46, TqUiProfile.touchMinHeight + 4)
    implicitWidth: 168

    Keys.onPressed: TqOverlayManager.markKeyboardNav()
    onPressed: {
        TqOverlayManager.markPointerNav()
        ripple.trigger(pressX, pressY)
    }
    onReleased: ripple.release()
    onCanceled: ripple.release()

    background: Rectangle {
        radius: TqTheme.radiusMd
        color: nav.active
               ? TqTheme.accentSoft
               : (nav.down
                  ? TqTheme.surfacePressed
                  : ((nav.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent"))

        Behavior on color { ColorAnimation { duration: TqTheme.animFast } }

        TqRipple {
            id: ripple
            anchors.fill: parent
        }

        TqFocusRing {
            target: nav
        }

        Rectangle {
            width: 3
            height: nav.active ? 22 : 0
            radius: 2
            anchors.left: parent.left
            anchors.leftMargin: 3
            anchors.verticalCenter: parent.verticalCenter
            color: TqTheme.accent

            Behavior on height { NumberAnimation { duration: TqTheme.animNormal; easing.type: Easing.OutCubic } }
        }
    }

    contentItem: RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 10
        spacing: 10

        TqIcon {
            visible: nav.iconName.length > 0
            name: nav.iconName
            size: TqTheme.sp(17)
            color: nav.active ? TqTheme.accent : TqTheme.textMuted
            Layout.preferredWidth: 20
        }

        Text {
            visible: nav.iconName.length === 0 && nav.glyph.length > 0
            text: nav.glyph
            font.family: TqTheme.fontFamily
            font.pixelSize: TqTheme.sp(15)
            color: nav.active ? TqTheme.accent : TqTheme.textMuted
            Layout.preferredWidth: 20
            horizontalAlignment: Text.AlignHCenter
        }

        Text {
            Layout.fillWidth: true
            text: nav.text
            font.family: TqTheme.fontFamily
            font.pixelSize: TqTheme.sp(13)
            font.weight: nav.active ? Font.DemiBold : Font.Normal
            color: nav.active ? TqTheme.textPrimary : TqTheme.textMuted
            elide: Text.ElideRight
        }

        Rectangle {
            visible: nav.badgeCount > 0
            radius: TqTheme.radiusPill
            implicitHeight: 20
            implicitWidth: Math.max(22, badgeTxt.implicitWidth + 10)
            color: nav.badgeTone === "danger" ? TqTheme.danger : TqTheme.accent

            Text {
                id: badgeTxt
                anchors.centerIn: parent
                text: nav.badgeCount > 99 ? "99+" : String(nav.badgeCount)
                font.family: TqTheme.fontFamily
                font.pixelSize: TqTheme.sp(11)
                font.weight: Font.DemiBold
                color: TqTheme.accentText
            }
        }
    }
}
