import QtQuick

Item {
    id: container

    // "parallax" | "vertical" | "fade"
    property string transitionMode: "parallax"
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

    function _resetItem(item, isVisible, zVal) {
        if (!item) return
        item.visible = isVisible
        item.z = zVal
        item.x = 0
        item.y = 0
        item.opacity = 1.0
    }

    function syncImmediate() {
        var list = contentHost.children
        for (var i = 0; i < list.length; ++i) {
            if (list[i] === outScrim) continue
            _resetItem(list[i], i === currentIndex, i === currentIndex ? 1 : 0)
        }
        outScrim.visible = false
        outScrim.opacity = 0.0
    }

    function _pageItems() {
        var list = contentHost.children
        var out = []
        for (var i = 0; i < list.length; ++i) {
            if (list[i] !== outScrim) out.push(list[i])
        }
        return out
    }

    function transitionPages(oldIdx, newIdx, dir) {
        var list = _pageItems()
        if (TqMotion.reduceAnimations || container.width <= 0) {
            syncImmediate()
            return
        }

        pageAnim.stop()
        if (_outgoingItem && _outgoingItem !== list[newIdx]) {
            _resetItem(_outgoingItem, false, 0)
        }

        var outItem = (oldIdx >= 0 && oldIdx < list.length) ? list[oldIdx] : null
        var inItem = (newIdx >= 0 && newIdx < list.length) ? list[newIdx] : null

        for (var i = 0; i < list.length; ++i) {
            if (list[i] !== outItem && list[i] !== inItem) {
                _resetItem(list[i], false, 0)
            }
        }

        _outgoingItem = outItem

        outXAnim.target = null
        outYAnim.target = null
        outOpAnim.target = null
        inXAnim.target = null
        inYAnim.target = null
        inOpAnim.target = null
        scrimAnim.target = null

        if (transitionMode === "parallax") {
            var w = container.width
            var enterShift = Math.round(w * 0.35)
            var parallaxShift = Math.round(w * 0.22)

            if (dir > 0) {
                // Forward push: incoming slides in on top, outgoing shifts left and dims
                if (outItem) {
                    _resetItem(outItem, true, 1)
                    outXAnim.target = outItem
                    outXAnim.to = -parallaxShift
                    outOpAnim.target = outItem
                    outOpAnim.to = 0.85
                }
                outScrim.visible = true
                outScrim.z = 2
                outScrim.opacity = 0.0
                scrimAnim.target = outScrim
                scrimAnim.to = 0.16

                if (inItem) {
                    _resetItem(inItem, true, 3)
                    inItem.x = enterShift
                    inItem.opacity = 0.0
                    inXAnim.target = inItem
                    inXAnim.to = 0
                    inOpAnim.target = inItem
                    inOpAnim.to = 1.0
                }
            } else {
                // Backward pop: outgoing slides out on top, incoming recovers from left parallax
                if (inItem) {
                    _resetItem(inItem, true, 1)
                    inItem.x = -parallaxShift
                    inItem.opacity = 0.85
                    inXAnim.target = inItem
                    inXAnim.to = 0
                    inOpAnim.target = inItem
                    inOpAnim.to = 1.0
                }
                outScrim.visible = true
                outScrim.z = 2
                outScrim.opacity = 0.16
                scrimAnim.target = outScrim
                scrimAnim.to = 0.0

                if (outItem) {
                    _resetItem(outItem, true, 3)
                    outXAnim.target = outItem
                    outXAnim.to = enterShift
                    outOpAnim.target = outItem
                    outOpAnim.to = 0.0
                }
            }
        } else if (transitionMode === "fade") {
            outScrim.visible = false
            if (outItem) {
                _resetItem(outItem, true, 0)
                outOpAnim.target = outItem
                outOpAnim.to = 0.0
            }
            if (inItem) {
                _resetItem(inItem, true, 1)
                inItem.opacity = 0.0
                inOpAnim.target = inItem
                inOpAnim.to = 1.0
            }
        } else {
            // "vertical"
            outScrim.visible = false
            if (outItem) {
                _resetItem(outItem, true, 0)
                outYAnim.target = outItem
                outYAnim.to = -dir * 8
                outOpAnim.target = outItem
                outOpAnim.to = 0.0
            }
            if (inItem) {
                _resetItem(inItem, true, 1)
                inItem.y = dir * 16
                inItem.opacity = 0.0
                inYAnim.target = inItem
                inYAnim.to = 0
                inOpAnim.target = inItem
                inOpAnim.to = 1.0
            }
        }

        if (outItem || inItem) {
            pageAnim.restart()
        }
    }

    Item {
        id: contentHost
        anchors.fill: parent

        Rectangle {
            id: outScrim
            anchors.fill: parent
            color: "#000000"
            visible: false
            opacity: 0.0
        }

        onChildrenChanged: {
            for (var i = 0; i < children.length; ++i) {
                if (children[i] === outScrim) continue
                children[i].width = Qt.binding(function() { return contentHost.width })
                children[i].height = Qt.binding(function() { return contentHost.height })
            }
            container.syncImmediate()
        }
    }

    ParallelAnimation {
        id: pageAnim
        NumberAnimation { id: outXAnim; property: "x"; duration: TqMotion.page; easing.type: Easing.OutCubic }
        NumberAnimation { id: outYAnim; property: "y"; duration: TqMotion.page; easing.type: Easing.OutCubic }
        NumberAnimation { id: outOpAnim; property: "opacity"; duration: TqMotion.normal; easing.type: Easing.OutCubic }
        NumberAnimation { id: inXAnim; property: "x"; duration: TqMotion.page; easing.type: Easing.OutCubic }
        NumberAnimation { id: inYAnim; property: "y"; duration: TqMotion.page; easing.type: Easing.OutCubic }
        NumberAnimation { id: inOpAnim; property: "opacity"; duration: TqMotion.normal; easing.type: Easing.OutCubic }
        NumberAnimation { id: scrimAnim; property: "opacity"; duration: TqMotion.page; easing.type: Easing.OutCubic }
        onFinished: {
            var list = container._pageItems()
            var active = (container.currentIndex >= 0 && container.currentIndex < list.length)
                         ? list[container.currentIndex]
                         : null
            if (container._outgoingItem && container._outgoingItem !== active) {
                container._resetItem(container._outgoingItem, false, 0)
            }
            if (active) {
                container._resetItem(active, true, 1)
            }
            outScrim.visible = false
            outScrim.opacity = 0.0
            container._outgoingItem = null
        }
    }
}
