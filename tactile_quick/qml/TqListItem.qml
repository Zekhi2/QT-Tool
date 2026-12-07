import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

T.AbstractButton {
    id: row

    property string title: ""
    property string valueText: ""
    property string badgeText: ""
    property string badgeTone: "accent"
    property string avatarGlyph: ""
    property color avatarColor: TqTheme.accent
    property bool active: false
    property bool showChevron: false

    hoverEnabled: TqUiProfile.hasHover
    implicitHeight: Math.max(46, TqUiProfile.touchMinHeight + 6)
    implicitWidth: 260

    onPressed: rowRipple.trigger(pressX, pressY)
    onReleased: rowRipple.release()
    onCanceled: rowRipple.release()

    background: Rectangle {
        radius: TqTheme.radiusMd
        color: row.active
               ? TqTheme.accentSoft
               : (row.down
                  ? TqTheme.surfacePressed
                  : ((row.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : "transparent"))
        Behavior on color { ColorAnimation { duration: TqMotion.fast } }

        TqRipple {
            id: rowRipple
            anchors.fill: parent
        }
    }

    contentItem: RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10

        Rectangle {
            visible: row.avatarGlyph.length > 0
            implicitWidth: 30
            implicitHeight: 30
            radius: 15
            color: row.avatarColor

            Text {
                anchors.centerIn: parent
                text: row.avatarGlyph
                font.family: TqTheme.fontFamily
                font.pixelSize: TqTheme.sp(14)
                font.weight: Font.DemiBold
                color: TqTheme.accentText
            }
        }

        Text {
            Layout.fillWidth: true
            text: row.title
            font.family: TqTheme.fontFamily
            font.pixelSize: TqTheme.sp(13)
            font.weight: row.active ? Font.DemiBold : Font.Normal
            color: TqTheme.textPrimary
            elide: Text.ElideRight
        }

        Text {
            visible: row.valueText.length > 0
            text: row.valueText
            font.family: TqTheme.monoFontFamily
            font.pixelSize: TqTheme.sp(12)
            color: row.active ? TqTheme.accent : TqTheme.textMuted
            elide: Text.ElideRight
        }

        TqBadge {
            visible: row.badgeText.length > 0
            text: row.badgeText
            tone: row.badgeTone
            implicitHeight: 20
        }

        TqIcon {
            visible: row.showChevron
            name: "chevron-right"
            size: TqTheme.sp(16)
            color: TqTheme.textMuted
        }
    }
}
