import QtQuick

Canvas {
    id: ring

    property real value: 0.0 // 0.0 .. 1.0
    property real animatedValue: value
    property bool indeterminate: false
    property real strokeWidth: 3.5
    property color trackColor: TqTheme.surfaceAlt
    property color activeColor: TqTheme.accent
    property real spinAngle: 0

    implicitWidth: 36
    implicitHeight: 36
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Immediate

    Behavior on animatedValue {
        enabled: !ring.indeterminate
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    NumberAnimation on spinAngle {
        running: ring.indeterminate && ring.visible
        from: 0
        to: Math.PI * 2
        duration: 950
        loops: Animation.Infinite
    }

    onAnimatedValueChanged: requestPaint()
    onSpinAngleChanged: if (indeterminate) requestPaint()
    onActiveColorChanged: requestPaint()
    onTrackColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)

        var r = Math.min(width, height) * 0.5 - strokeWidth
        if (r <= 1) return

        var cx = width * 0.5
        var cy = height * 0.5

        ctx.lineCap = "round"
        ctx.lineWidth = strokeWidth

        ctx.beginPath()
        ctx.strokeStyle = trackColor
        ctx.arc(cx, cy, r, 0, Math.PI * 2, false)
        ctx.stroke()

        ctx.beginPath()
        ctx.strokeStyle = activeColor
        if (indeterminate) {
            var start = -Math.PI * 0.5 + spinAngle
            ctx.arc(cx, cy, r, start, start + Math.PI * 0.65, false)
        } else {
            var clamped = Math.max(0, Math.min(1, animatedValue))
            if (clamped > 0.002) {
                var a0 = -Math.PI * 0.5
                ctx.arc(cx, cy, r, a0, a0 + Math.PI * 2 * clamped, false)
            }
        }
        ctx.stroke()
    }
}
