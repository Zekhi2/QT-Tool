import QtQuick

Item {
    id: wrap

    default property alias contentData: inner.data

    clip: true
    implicitWidth: inner.implicitWidth
    implicitHeight: inner.implicitHeight

    Behavior on implicitHeight {
        NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
    }

    Item {
        id: inner
        width: wrap.width
        implicitHeight: childrenRect.height
        implicitWidth: childrenRect.width
    }
}
