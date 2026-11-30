import QtQuick

Item {
    id: root

    property color rippleColor: TqTheme.rippleColor
    property int clipRadius: TqTheme.radiusMd
    property bool circular: false
    property int _nextSlot: 0
    property int _activeSlot: -1

    clip: true

    function trigger(px, py) {
        if (TqMotion.reduceAnimations) {
            return
        }
        var cx = circular ? width * 0.5 : ((px !== undefined && px >= 0) ? px : width * 0.5)
        var cy = circular ? height * 0.5 : ((py !== undefined && py >= 0) ? py : height * 0.5)

        var targetD
        if (circular) {
            targetD = Math.max(20, Math.min(width, height))
        } else {
            var dx = Math.max(cx, width - cx)
            var dy = Math.max(cy, height - cy)
            targetD = Math.max(24, Math.sqrt(dx * dx + dy * dy) * 2.3)
        }

        var slotIdx = _nextSlot
        _nextSlot = (_nextSlot + 1) % slotPool.count
        _activeSlot = slotIdx

        var slot = slotPool.itemAt(slotIdx)
        if (slot) {
            slot.fire(cx, cy, targetD)
        }
    }

    function release() {
        if (_activeSlot >= 0 && _activeSlot < slotPool.count) {
            var slot = slotPool.itemAt(_activeSlot)
            if (slot) {
                slot.fadeOut()
            }
        }
        _activeSlot = -1
    }

    Repeater {
        id: slotPool
        model: 3

        delegate: Item {
            anchors.fill: parent

            function fire(cx, cy, targetD) {
                fadeOutAnim.stop()
                wave.cx = cx
                wave.cy = cy
                wave.targetDiameter = targetD
                expandAnim.restart()
            }

            function fadeOut() {
                if (wave.opacity > 0.01) {
                    fadeOutAnim.restart()
                }
            }

            Rectangle {
                id: wave
                property real cx: 0
                property real cy: 0
                property real diameter: 0
                property real targetDiameter: 40

                width: diameter
                height: diameter
                x: cx - diameter * 0.5
                y: cy - diameter * 0.5
                radius: diameter * 0.5
                color: root.rippleColor
                opacity: 0.0
            }

            ParallelAnimation {
                id: expandAnim
                NumberAnimation {
                    target: wave
                    property: "diameter"
                    from: 10
                    to: wave.targetDiameter
                    duration: TqMotion.rippleExpand
                    easing.type: Easing.OutQuad
                }
                NumberAnimation {
                    target: wave
                    property: "opacity"
                    from: 0.0
                    to: 1.0
                    duration: TqMotion.fast
                    easing.type: Easing.OutCubic
                }
            }

            NumberAnimation {
                id: fadeOutAnim
                target: wave
                property: "opacity"
                to: 0.0
                duration: TqMotion.rippleFade
                easing.type: Easing.OutCubic
            }
        }
    }
}
