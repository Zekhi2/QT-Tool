import QtQuick

Item {
    id: wrap

    property bool shown: true
    default property alias contentData: inner.data

    implicitWidth: inner.implicitWidth
    implicitHeight: inner.implicitHeight
    opacity: shown ? 1.0 : 0.0
    visible: opacity > 0.01

    Behavior on opacity {
        NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
    }

    Item {
        id: inner
        anchors.fill: parent
        implicitHeight: childrenRect.height
        implicitWidth: childrenRect.width
    }
}
