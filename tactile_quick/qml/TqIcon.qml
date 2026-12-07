import QtQuick

Canvas {
    id: icon

    property string name: ""
    property int size: TqTheme.sp(18)
    property color color: TqTheme.textPrimary
    property real strokeWidth: 1.9
    property real morphProgress: 0.0
    property real crossProgress: 0.0

    implicitWidth: size
    implicitHeight: size
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Immediate

    Behavior on morphProgress {
        NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
    }
    Behavior on crossProgress {
        NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
    }

    onNameChanged: requestPaint()
    onColorChanged: requestPaint()
    onStrokeWidthChanged: requestPaint()
    onMorphProgressChanged: requestPaint()
    onCrossProgressChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()

    onPaint: {
        if (width <= 0 || height <= 0) return
        var ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        if (!name || name.length === 0) return

        ctx.save()
        ctx.scale(width / 24.0, height / 24.0)
        ctx.strokeStyle = color
        ctx.fillStyle = color
        ctx.lineWidth = strokeWidth
        ctx.lineCap = "round"
        ctx.lineJoin = "round"

        function line(x1, y1, x2, y2) {
            ctx.beginPath()
            ctx.moveTo(x1, y1)
            ctx.lineTo(x2, y2)
            ctx.stroke()
        }
        function poly(pts, close) {
            ctx.beginPath()
            ctx.moveTo(pts[0][0], pts[0][1])
            for (var i = 1; i < pts.length; ++i) {
                ctx.lineTo(pts[i][0], pts[i][1])
            }
            if (close) ctx.closePath()
            ctx.stroke()
        }
        function circle(cx, cy, r, fill) {
            ctx.beginPath()
            ctx.arc(cx, cy, r, 0, Math.PI * 2, false)
            if (fill) ctx.fill()
            else ctx.stroke()
        }
        function lerp(a, b, t) {
            return a + (b - a) * t
        }

        var effCross = crossProgress

        switch (name) {
        case "back":
            line(19, 12, 5, 12)
            poly([[12, 19], [5, 12], [12, 5]], false)
            break
        case "forward":
            line(5, 12, 19, 12)
            poly([[12, 5], [19, 12], [12, 19]], false)
            break
        case "close":
            line(6, 6, 18, 18)
            line(18, 6, 6, 18)
            break
        case "check":
            poly([[5, 12.5], [10, 17.5], [19, 7]], false)
            break
        case "menu":
            line(4, 6.5, 20, 6.5)
            line(4, 12, 20, 12)
            line(4, 17.5, 20, 17.5)
            break
        case "menu-back": {
            var t = Math.max(0, Math.min(1, morphProgress))
            // Top bar -> top chevron leg
            line(lerp(4, 5, t), lerp(6.5, 12, t), lerp(20, 12, t), lerp(6.5, 5.5, t))
            // Middle bar -> shaft
            line(lerp(4, 5, t), 12, lerp(20, 19, t), 12)
            // Bottom bar -> bottom chevron leg
            line(lerp(4, 5, t), lerp(17.5, 12, t), lerp(20, 12, t), lerp(17.5, 18.5, t))
            break
        }
        case "more":
            circle(12, 5.5, 1.5, true)
            circle(12, 12, 1.5, true)
            circle(12, 18.5, 1.5, true)
            break
        case "search":
            circle(10.5, 10.5, 6, false)
            line(15, 15, 20, 20)
            break
        case "plus":
            line(12, 5, 12, 19)
            line(5, 12, 19, 12)
            break
        case "minus":
            line(5, 12, 19, 12)
            break
        case "chevron-down":
            poly([[6, 9], [12, 15], [18, 9]], false)
            break
        case "chevron-up":
            poly([[6, 15], [12, 9], [18, 15]], false)
            break
        case "chevron-right":
            poly([[9, 6], [15, 12], [9, 18]], false)
            break
        case "chevron-left":
            poly([[15, 6], [9, 12], [15, 18]], false)
            break
        case "sort-asc":
            poly([[7, 14.5], [12, 9.5], [17, 14.5]], false)
            break
        case "sort-desc":
            poly([[7, 9.5], [12, 14.5], [17, 9.5]], false)
            break
        case "drag":
            circle(9, 6.5, 1.3, true)
            circle(15, 6.5, 1.3, true)
            circle(9, 12, 1.3, true)
            circle(15, 12, 1.3, true)
            circle(9, 17.5, 1.3, true)
            circle(15, 17.5, 1.3, true)
            break
        case "eye-off":
            effCross = 1.0
            // fallthrough intentional
        case "eye":
            ctx.beginPath()
            ctx.moveTo(2.5, 12)
            ctx.quadraticCurveTo(12, 4.5, 21.5, 12)
            ctx.quadraticCurveTo(12, 19.5, 2.5, 12)
            ctx.stroke()
            circle(12, 12, 2.8, false)
            break
        case "sun":
            circle(12, 12, 4, false)
            line(12, 2.5, 12, 4.8)
            line(12, 19.2, 12, 21.5)
            line(2.5, 12, 4.8, 12)
            line(19.2, 12, 21.5, 12)
            line(5.3, 5.3, 6.9, 6.9)
            line(17.1, 17.1, 18.7, 18.7)
            line(18.7, 5.3, 17.1, 6.9)
            line(6.9, 17.1, 5.3, 18.7)
            break
        case "moon":
            ctx.beginPath()
            ctx.arc(13, 12, 7.2, Math.PI * 0.35, Math.PI * 1.65, false)
            ctx.quadraticCurveTo(10.5, 12, 15.6, 17.5)
            ctx.stroke()
            break
        case "minimize":
            line(6, 12.5, 18, 12.5)
            break
        case "maximize":
            ctx.strokeRect(5.5, 5.5, 13, 13)
            break
        case "restore":
            ctx.strokeRect(5, 8.5, 10.5, 10.5)
            poly([[8.5, 8.5], [8.5, 5], [19, 5], [19, 15.5], [15.5, 15.5]], false)
            break
        case "settings":
            circle(12, 12, 3.2, false)
            for (var k = 0; k < 8; ++k) {
                var a = k * Math.PI / 4.0
                line(12 + Math.cos(a) * 6.2, 12 + Math.sin(a) * 6.2,
                     12 + Math.cos(a) * 8.8, 12 + Math.sin(a) * 8.8)
            }
            break
        case "trash":
            line(4.5, 6.5, 19.5, 6.5)
            poly([[9, 6.5], [9.8, 4], [14.2, 4], [15, 6.5]], false)
            poly([[6.5, 6.5], [7.5, 19.5], [16.5, 19.5], [17.5, 6.5]], false)
            line(10, 10, 10, 16)
            line(14, 10, 14, 16)
            break
        case "copy":
            ctx.strokeRect(8.5, 8.5, 10.5, 11.5)
            poly([[6.5, 15.5], [5, 15.5], [5, 4.5], [14.5, 4.5], [14.5, 6]], false)
            break
        case "edit":
            poly([[4.5, 19.5], [5.5, 15], [16, 4.5], [19.5, 8], [9, 18.5]], true)
            line(14, 6.5, 17.5, 10)
            break
        case "filter":
            poly([[3.5, 5.5], [20.5, 5.5], [14, 13], [14, 18.5], [10, 20], [10, 13]], true)
            break
        case "info":
            circle(12, 12, 8.5, false)
            line(12, 11, 12, 16)
            circle(12, 8, 1.0, true)
            break
        case "warn":
            poly([[12, 4], [21, 19.5], [3, 19.5]], true)
            line(12, 10, 12, 14)
            circle(12, 16.8, 0.9, true)
            break
        case "error":
            circle(12, 12, 8.5, false)
            line(9, 9, 15, 15)
            line(15, 9, 9, 15)
            break
        case "bolt":
            poly([[13, 3], [5.5, 13], [12, 13], [11, 21], [18.5, 11], [12, 11]], true)
            break
        case "star":
            poly([
                [12, 3.5], [14.6, 8.8], [20.4, 9.6], [16.2, 13.7], [17.2, 19.5],
                [12, 16.7], [6.8, 19.5], [7.8, 13.7], [3.6, 9.6], [9.4, 8.8]
            ], true)
            break
        case "grid":
            ctx.strokeRect(4.5, 4.5, 6, 6)
            ctx.strokeRect(13.5, 4.5, 6, 6)
            ctx.strokeRect(4.5, 13.5, 6, 6)
            ctx.strokeRect(13.5, 13.5, 6, 6)
            break
        case "list":
            circle(5.5, 7, 1.1, true)
            circle(5.5, 12, 1.1, true)
            circle(5.5, 17, 1.1, true)
            line(9.5, 7, 19.5, 7)
            line(9.5, 12, 19.5, 12)
            line(9.5, 17, 19.5, 17)
            break
        case "terminal":
            ctx.strokeRect(3.5, 5, 17, 14)
            poly([[7.5, 9.5], [10.5, 12], [7.5, 14.5]], false)
            line(12.5, 14.5, 16.5, 14.5)
            break
        case "swap":
            line(4.5, 8.5, 19.5, 8.5)
            poly([[16, 5], [19.5, 8.5], [16, 12]], false)
            line(19.5, 15.5, 4.5, 15.5)
            poly([[8, 12], [4.5, 15.5], [8, 19]], false)
            break
        case "sliders":
            line(4, 7, 20, 7)
            circle(9, 7, 2, false)
            line(4, 12, 20, 12)
            circle(15, 12, 2, false)
            line(4, 17, 20, 17)
            circle(10, 17, 2, false)
            break
        case "keyboard":
            ctx.strokeRect(3.5, 6, 17, 12)
            line(6.5, 9.5, 8.5, 9.5)
            line(11, 9.5, 13, 9.5)
            line(15.5, 9.5, 17.5, 9.5)
            line(7, 14.5, 17, 14.5)
            break
        case "calendar":
            ctx.strokeRect(4, 5.5, 16, 14.5)
            line(4, 9.5, 20, 9.5)
            line(8, 3.5, 8, 7)
            line(16, 3.5, 16, 7)
            break
        case "pin":
            poly([[8, 4.5], [16, 4.5], [15, 10], [18, 13.5], [6, 13.5], [9, 10]], true)
            line(12, 13.5, 12, 20.5)
            break
        case "archive":
            ctx.strokeRect(3.5, 4.5, 17, 4.5)
            poly([[5, 9], [5, 19], [19, 19], [19, 9]], false)
            line(10, 13, 14, 13)
            break
        case "undo":
            poly([[8.5, 5.5], [4.5, 9.5], [8.5, 13.5]], false)
            ctx.beginPath()
            ctx.moveTo(5, 9.5)
            ctx.lineTo(14, 9.5)
            ctx.arc(14, 14, 4.5, -Math.PI * 0.5, Math.PI * 0.5, false)
            ctx.lineTo(9, 18.5)
            ctx.stroke()
            break
        }

        // Animated diagonal slash (CrossLine)
        if (effCross > 0.02) {
            var p = Math.max(0, Math.min(1, effCross))
            var sx = 4.2
            var sy = 4.2
            var ex = sx + (19.8 - sx) * p
            var ey = sy + (19.8 - sy) * p
            ctx.save()
            ctx.globalCompositeOperation = "destination-out"
            ctx.lineWidth = strokeWidth + 2.2
            line(sx, sy - 1.1, ex, ey - 1.1)
            ctx.restore()
            ctx.strokeStyle = color
            ctx.lineWidth = strokeWidth
            line(sx, sy, ex, ey)
        }

        ctx.restore()
    }
}
