import QtQuick
import QtQuick.Controls
import QtQuick.Templates as T

Item {
    id: root

    property alias model: list.model
    property alias delegate: list.delegate
    property alias spacing: list.spacing
    property alias count: list.count
    property alias currentIndex: list.currentIndex
    property alias listView: list

    // "bottom" (append stream) | "top" (prepend stream)
    property string stickEdge: "bottom"
    property bool autoStickBottom: true
    property bool stickyBottom: true
    property int unreadCount: 0
    property int bottomThreshold: 24
    property bool showScrollToBottomFab: true
    property string floatingSectionText: ""

    property int _prevCount: 0
    property bool _programmaticScroll: false
    property bool _suppressStickyCheck: false

    readonly property bool _hasOverflow: list.contentHeight > list.height + bottomThreshold
    readonly property bool _fabVisible: showScrollToBottomFab && !stickyBottom && _hasOverflow

    implicitWidth: 320
    implicitHeight: 240

    function isAtLatestEdge() {
        var maxY = Math.max(0, list.contentHeight - list.height)
        if (stickEdge === "top") {
            return list.contentY <= bottomThreshold
        }
        return (maxY - list.contentY) <= bottomThreshold
    }

    function computeScrollTo(itemTop, itemBottom, margin) {
        var m = margin !== undefined ? margin : 12
        var viewH = list.height
        var maxY = Math.max(0, list.contentHeight - viewH)
        var curY = list.contentY
        var targetTop = itemTop - m
        var targetBottom = itemBottom + m
        var desiredY = curY
        if (targetBottom > curY + viewH) {
            desiredY = targetBottom - viewH
        }
        if (targetTop < desiredY) {
            desiredY = targetTop
        }
        return Math.max(0, Math.min(maxY, desiredY))
    }

    function ensureIndexVisible(idx, margin) {
        if (idx < 0 || idx >= list.count) return
        list.positionViewAtIndex(idx, ListView.Contain)
        var item = list.itemAtIndex(idx)
        if (!item) return
        var targetY = computeScrollTo(item.y, item.y + item.height, margin)
        if (Math.abs(targetY - list.contentY) > 1) {
            _programmaticScroll = true
            list.contentY = targetY
            _programmaticScroll = false
        }
    }

    function scrollToLatest(animated) {
        var maxY = Math.max(0, list.contentHeight - list.height)
        var destY = stickEdge === "top" ? 0 : maxY
        stickyBottom = true
        unreadCount = 0
        if (!animated || TqMotion.reduceAnimations || Math.abs(list.contentY - destY) < 2) {
            scrollAnim.stop()
            _programmaticScroll = true
            list.contentY = destY
            _programmaticScroll = false
            _suppressStickyCheck = false
            return
        }
        scrollAnim.stop()
        scrollAnim.to = destY
        scrollAnim.restart()
    }

    function scrollToBottom(animated) {
        scrollToLatest(animated)
    }

    function _handleCountUpdate(newCount) {
        var delta = newCount - root._prevCount
        root._prevCount = newCount
        if (delta > 0) {
            if (root.autoStickBottom && root.stickyBottom) {
                root._suppressStickyCheck = true
                Qt.callLater(function() {
                    if (root.autoStickBottom && root.stickyBottom) {
                        root.scrollToLatest(false)
                    } else {
                        root._suppressStickyCheck = false
                    }
                })
            } else if (!root.stickyBottom) {
                root.unreadCount += delta
            }
        } else if (newCount === 0) {
            root.unreadCount = 0
            root.stickyBottom = true
        }
    }

    NumberAnimation {
        id: scrollAnim
        target: list
        property: "contentY"
        duration: TqMotion.normal
        easing.type: Easing.OutCubic
        onRunningChanged: root._programmaticScroll = running
        onFinished: root._suppressStickyCheck = false
    }

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: TqScrollBar {}

        Component.onCompleted: root._prevCount = count
        onModelChanged: root._prevCount = count
        onCountChanged: root._handleCountUpdate(count)

        Connections {
            target: (list.model && typeof list.model === "object") ? list.model : null
            ignoreUnknownSignals: true
            function onRowsInserted(parent, first, last) {
                var added = Math.max(0, last - first + 1)
                root._handleCountUpdate(root._prevCount + added)
            }
            function onModelReset() {
                root._prevCount = list.count
                root.unreadCount = 0
                root.stickyBottom = true
            }
        }

        onContentHeightChanged: {
            if (root.stickEdge === "bottom"
                && root.autoStickBottom
                && root.stickyBottom
                && !moving && !dragging && !flicking) {
                root._suppressStickyCheck = true
                Qt.callLater(function() {
                    if (root.autoStickBottom && root.stickyBottom) {
                        root.scrollToLatest(false)
                    } else {
                        root._suppressStickyCheck = false
                    }
                })
            }
        }

        onContentYChanged: {
            if (root._programmaticScroll || root._suppressStickyCheck) return
            if (root.isAtLatestEdge()) {
                root.stickyBottom = true
                root.unreadCount = 0
            } else if (contentHeight > height + root.bottomThreshold) {
                root.stickyBottom = false
            }
        }
    }

    TqFloatingSectionPill {
        targetView: list
        text: root.floatingSectionText
    }

    // Floating Jump-to-Latest FAB + Unread Badge
    Item {
        id: fabWrap
        z: 20
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 16
        anchors.bottomMargin: 14
        width: 40
        height: 40
        visible: opacity > 0.01
        opacity: root._fabVisible ? 1.0 : 0.0
        scale: root._fabVisible ? 1.0 : 0.78

        Behavior on opacity { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }

        T.AbstractButton {
            id: jumpBtn
            objectName: "streamJumpButton"
            anchors.fill: parent
            hoverEnabled: TqUiProfile.hasHover
            Accessible.role: Accessible.Button
            Accessible.name: root.stickEdge === "top" ? "回到顶部" : "回到底部"

            onPressed: jumpRipple.trigger(pressX, pressY)
            onReleased: jumpRipple.release()
            onCanceled: jumpRipple.release()
            onClicked: root.scrollToLatest(true)

            background: Rectangle {
                radius: width * 0.5
                color: jumpBtn.down
                       ? TqTheme.surfacePressed
                       : ((jumpBtn.hovered && TqUiProfile.hasHover) ? TqTheme.surfaceHover : TqTheme.surface)
                border.width: 1
                border.color: TqTheme.outline

                Behavior on color { ColorAnimation { duration: TqMotion.fast } }

                TqElevation {
                    level: root._fabVisible ? "md" : "none"
                }

                TqRipple {
                    id: jumpRipple
                    anchors.fill: parent
                    circular: true
                }
            }

            contentItem: Item {
                TqIcon {
                    anchors.centerIn: parent
                    name: root.stickEdge === "top" ? "chevron-up" : "chevron-down"
                    size: TqTheme.sp(18)
                    color: TqTheme.textPrimary
                }
            }
        }

        Rectangle {
            visible: root.unreadCount > 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.top
            anchors.bottomMargin: -6
            radius: TqTheme.radiusPill
            implicitHeight: 18
            implicitWidth: Math.max(20, unreadTxt.implicitWidth + 10)
            color: TqTheme.accent

            Text {
                id: unreadTxt
                anchors.centerIn: parent
                text: root.unreadCount > 99 ? "99+" : String(root.unreadCount)
                font.family: TqTheme.fontFamily
                font.pixelSize: TqTheme.sp(10)
                font.weight: Font.DemiBold
                color: TqTheme.accentText
            }
        }
    }
}
