import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root

    property string title: ""
    default property alias actionData: actionSlot.data

    implicitHeight: Math.max(24, label.implicitHeight)
    spacing: 8

    Text {
        id: label
        text: root.title
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(13)
        font.weight: Font.DemiBold
        color: TqTheme.accent
        elide: Text.ElideRight
        Layout.fillWidth: true
    }

    RowLayout {
        id: actionSlot
        spacing: 6
    }
}
