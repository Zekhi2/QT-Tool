import QtQuick

Item {
    id: container

    property int currentIndex: 0
    property int _prevIndex: 0
    property Item _outgoingItem: null
    default property alias pages: contentHost.data

    clip: true

    onCurrentIndexChanged: {
        var oldIdx = _prevIndex
        if (oldIdx === currentIndex) {
            return
        }
        var dir = currentIndex >= oldIdx ? 1 : -1
        _prevIndex = currentIndex
        transitionPages(oldIdx, currentIndex, dir)
    }

    Component.onCompleted: syncImmediate()

    function syncImmediate() {
        var list = contentHost.children
        for (var i = 0; i < list.length; ++i) {
            var item = list[i]
            item.visible = (i === currentIndex)
            item.z = (i === currentIndex) ? 1 : 0
            item.y = 0
            item.opacity = 1.0
        }
    }

    function transitionPages(oldIdx, newIdx, dir) {
        var list = contentHost.children
        if (TqMotion.reduceAnimations) {
            syncImmediate()
            return
        }

        pageAnim.stop()
        if (_outgoingItem && _outgoingItem !== list[newIdx]) {
            _outgoingItem.visible = false
            _outgoingItem.y = 0
            _outgoingItem.opacity = 1.0
        }

        var outItem = (oldIdx >= 0 && oldIdx < list.length) ? list[oldIdx] : null
        var inItem = (newIdx >= 0 && newIdx < list.length) ? list[newIdx] : null

        for (var i = 0; i < list.length; ++i) {
            if (list[i] !== outItem && list[i] !== inItem) {
                list[i].visible = false
                list[i].z = 0
                list[i].y = 0
                list[i].opacity = 1.0
            }
        }

        _outgoingItem = outItem
        if (outItem) {
            outItem.visible = true
            outItem.z = 0
            outItem.y = 0
            outItem.opacity = 1.0
            outYAnim.target = outItem
            outYAnim.to = -dir * 8
            outOpAnim.target = outItem
        }
        if (inItem) {
            inItem.visible = true
            inItem.z = 1
            inItem.y = dir * 16
            inItem.opacity = 0.0
            inYAnim.target = inItem
            inOpAnim.target = inItem
        }

        if (outItem || inItem) {
            pageAnim.restart()
        }
    }

    Item {
        id: contentHost
        anchors.fill: parent
        onChildrenChanged: {
            for (var i = 0; i < children.length; ++i) {
                children[i].width = Qt.binding(function() { return contentHost.width })
                children[i].height = Qt.binding(function() { return contentHost.height })
            }
            container.syncImmediate()
        }
    }

    ParallelAnimation {
        id: pageAnim
        NumberAnimation {
            id: outYAnim
            property: "y"
            duration: TqMotion.page
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            id: outOpAnim
            property: "opacity"
            to: 0.0
            duration: TqMotion.fast
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            id: inYAnim
            property: "y"
            to: 0
            duration: TqMotion.page
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            id: inOpAnim
            property: "opacity"
            to: 1.0
            duration: TqMotion.normal
            easing.type: Easing.OutCubic
        }
        onFinished: {
            if (container._outgoingItem && container._outgoingItem !== contentHost.children[container.currentIndex]) {
                container._outgoingItem.visible = false
                container._outgoingItem.y = 0
                container._outgoingItem.opacity = 1.0
            }
            container._outgoingItem = null
        }
    }
}
