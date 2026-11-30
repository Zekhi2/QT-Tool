import QtQuick

Rectangle {
    id: card

    property int padding: 14
    property color surfaceColor: TqTheme.surface
    default property alias contentData: container.data

    radius: TqTheme.radiusLg
    color: surfaceColor
    border.width: 1
    border.color: TqTheme.outline

    Item {
        id: container
        anchors.fill: parent
        anchors.margins: card.padding
    }
}
