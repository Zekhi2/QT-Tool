import QtQuick

Item {
    id: container

    // "parallax" | "vertical" | "fade"
    property string transitionMode: "parallax"
    property bool snapshotDuringTransition: !TqUiProfile.softwareRenderer
    property bool interactiveSwipe: true
    property int edgeSwipeWidth: 28
    property int currentIndex: 0
    property int _prevIndex: 0
    property Item _outgoingItem: null
    property bool _swipeActive: false
    property int _swipeTargetIdx: -1
    property Item _swipeCurr: null
    property Item _swipePrev: null
    property bool _swipeCommit: false
    default property alias pages: contentHost.data

    signal interactiveBackTriggered(int newIndex)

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
    Component.onDestruction: _clearAllSnapshots()

    readonly property bool _canSnapshot: snapshotDuringTransition
                                         && !TqUiProfile.softwareRenderer
                                         && GraphicsInfo.api !== GraphicsInfo.Software
                                         && GraphicsInfo.api !== GraphicsInfo.Unknown

    function _setSnapshot(item, on) {
        if (!item) return
        if (on && _canSnapshot) {
            item.layer.enabled = true
        } else if (item.layer.enabled) {
            item.layer.enabled = false
        }
    }

    function _clearAllSnapshots() {
        var list = _pageItems()
        for (var i = 0; i < list.length; ++i) {
            _setSnapshot(list[i], false)
            list[i].enabled = true
        }
    }

    function _resetItem(item, isVisible, zVal) {
        if (!item) return
        _setSnapshot(item, false)
        item.enabled = true
        item.visible = isVisible
        item.z = zVal
        item.x = 0
        item.y = 0
        item.opacity = 1.0
    }

    function syncImmediate() {
        var list = _pageItems()
        for (var i = 0; i < list.length; ++i) {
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
        swipeSettleAnim.stop()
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
                if (outItem) {
                    _resetItem(outItem, true, 1)
                    outItem.enabled = false
                    _setSnapshot(outItem, true)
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
                    _setSnapshot(inItem, true)
                    inItem.x = enterShift
                    inItem.opacity = 0.0
                    inXAnim.target = inItem
                    inXAnim.to = 0
                    inOpAnim.target = inItem
                    inOpAnim.to = 1.0
                }
            } else {
                if (inItem) {
                    _resetItem(inItem, true, 1)
                    _setSnapshot(inItem, true)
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
                    outItem.enabled = false
                    _setSnapshot(outItem, true)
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
                outItem.enabled = false
                _setSnapshot(outItem, true)
                outOpAnim.target = outItem
                outOpAnim.to = 0.0
            }
            if (inItem) {
                _resetItem(inItem, true, 1)
                _setSnapshot(inItem, true)
                inItem.opacity = 0.0
                inOpAnim.target = inItem
                inOpAnim.to = 1.0
            }
        } else {
            outScrim.visible = false
            if (outItem) {
                _resetItem(outItem, true, 0)
                outItem.enabled = false
                _setSnapshot(outItem, true)
                outYAnim.target = outItem
                outYAnim.to = -dir * 8
                outOpAnim.target = outItem
                outOpAnim.to = 0.0
            }
            if (inItem) {
                _resetItem(inItem, true, 1)
                _setSnapshot(inItem, true)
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

    // Left-edge interruptible swipe-back gesture strip
    MouseArea {
        id: edgeSwipeArea
        x: 0
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: container.edgeSwipeWidth
        z: 20
        enabled: container.interactiveSwipe && container.transitionMode === "parallax" && container.currentIndex > 0 && !TqMotion.reduceAnimations
        acceptedButtons: Qt.LeftButton

        property real startGlobalX: 0
        property real lastGlobalX: 0
        property double lastMs: 0
        property real velocityX: 0

        onPressed: function(mouse) {
            var list = container._pageItems()
            var targetIdx = container.currentIndex - 1
            if (targetIdx < 0 || container.currentIndex >= list.length) {
                mouse.accepted = false
                return
            }
            pageAnim.stop()
            swipeSettleAnim.stop()

            container._swipeActive = true
            container._swipeTargetIdx = targetIdx
            container._swipeCurr = list[container.currentIndex]
            container._swipePrev = list[targetIdx]

            startGlobalX = mapToItem(container, mouse.x, 0).x
            lastGlobalX = startGlobalX
            lastMs = Date.now()
            velocityX = 0

            var parallaxShift = Math.round(container.width * 0.22)
            container._resetItem(container._swipePrev, true, 1)
            container._swipePrev.x = -parallaxShift
            container._swipePrev.opacity = 0.85
            container._setSnapshot(container._swipePrev, true)

            outScrim.visible = true
            outScrim.z = 2
            outScrim.opacity = 0.16

            container._resetItem(container._swipeCurr, true, 3)
            container._setSnapshot(container._swipeCurr, true)
        }

        onPositionChanged: function(mouse) {
            if (!container._swipeActive || !container._swipeCurr || !container._swipePrev) return
            var curX = mapToItem(container, mouse.x, 0).x
            var now = Date.now()
            var dt = Math.max(0.008, (now - lastMs) / 1000.0)
            var instantV = (curX - lastGlobalX) / dt
            velocityX = velocityX * 0.4 + instantV * 0.6
            lastGlobalX = curX
            lastMs = now

            var w = Math.max(1, container.width)
            var dx = Math.max(0, Math.min(w, curX - startGlobalX))
            var p = dx / w
            var parallaxShift = Math.round(w * 0.22)

            container._swipeCurr.x = dx
            container._swipeCurr.opacity = 1.0 - 0.15 * p
            container._swipePrev.x = -parallaxShift * (1.0 - p)
            container._swipePrev.opacity = 0.85 + 0.15 * p
            outScrim.opacity = 0.16 * (1.0 - p)
        }

        function finishSwipe(canceled) {
            if (!container._swipeActive) return
            container._swipeActive = false
            if (!container._swipeCurr || !container._swipePrev) return

            var w = Math.max(1, container.width)
            var parallaxShift = Math.round(w * 0.22)
            var commit = !canceled && (container._swipeCurr.x > w * 0.30 || velocityX > 450)
            container._swipeCommit = commit

            swCurrX.target = container._swipeCurr
            swCurrOp.target = container._swipeCurr
            swPrevX.target = container._swipePrev
            swPrevOp.target = container._swipePrev
            swScrimOp.target = outScrim

            if (commit) {
                swCurrX.to = w
                swCurrOp.to = 0.0
                swPrevX.to = 0
                swPrevOp.to = 1.0
                swScrimOp.to = 0.0
            } else {
                swCurrX.to = 0
                swCurrOp.to = 1.0
                swPrevX.to = -parallaxShift
                swPrevOp.to = 0.85
                swScrimOp.to = 0.16
            }
            swipeSettleAnim.restart()
        }

        onReleased: finishSwipe(false)
        onCanceled: finishSwipe(true)
    }

    ParallelAnimation {
        id: swipeSettleAnim
        NumberAnimation { id: swCurrX; property: "x"; duration: TqMotion.normal; easing.type: Easing.OutCubic }
        NumberAnimation { id: swCurrOp; property: "opacity"; duration: TqMotion.normal; easing.type: Easing.OutCubic }
        NumberAnimation { id: swPrevX; property: "x"; duration: TqMotion.normal; easing.type: Easing.OutCubic }
        NumberAnimation { id: swPrevOp; property: "opacity"; duration: TqMotion.normal; easing.type: Easing.OutCubic }
        NumberAnimation { id: swScrimOp; property: "opacity"; duration: TqMotion.normal; easing.type: Easing.OutCubic }
        onFinished: {
            if (container._swipeCommit && container._swipeTargetIdx >= 0) {
                container._resetItem(container._swipeCurr, false, 0)
                container._resetItem(container._swipePrev, true, 1)
                var committedIdx = container._swipeTargetIdx
                container._prevIndex = committedIdx
                container.currentIndex = committedIdx
                container.interactiveBackTriggered(committedIdx)
            } else {
                container._resetItem(container._swipePrev, false, 0)
                container._resetItem(container._swipeCurr, true, 1)
            }
            outScrim.visible = false
            outScrim.opacity = 0.0
            container._swipeCurr = null
            container._swipePrev = null
            container._swipeTargetIdx = -1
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
