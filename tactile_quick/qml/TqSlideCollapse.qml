import QtQuick

Item {
    id: wrap

    property bool expanded: true
    default property alias contentData: inner.data

    clip: true
    implicitWidth: inner.implicitWidth
    implicitHeight: expanded ? inner.implicitHeight : 0
    opacity: expanded ? 1.0 : 0.0
    visible: implicitHeight > 0 || expanded

    Behavior on implicitHeight {
        NumberAnimation { duration: TqTheme.animNormal; easing.type: Easing.OutCubic }
    }
    Behavior on opacity {
        NumberAnimation { duration: TqTheme.animNormal; easing.type: Easing.OutCubic }
    }

    Item {
        id: inner
        width: wrap.width
        implicitHeight: childrenRect.height
        implicitWidth: childrenRect.width
    }
}
