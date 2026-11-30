import QtQuick

Canvas {
    id: chart

    property var values: []
    property real minValue: 0
    property real maxValue: 100
    property color strokeColor: TqTheme.accent
    property color fillColor: TqTheme.accentSoft
    property color gridColor: TqTheme.divider

    // Software-renderer friendly 2D Canvas sparkline
    renderTarget: Canvas.Image
    renderStrategy: Canvas.Immediate

    onValuesChanged: requestPaint()
    onStrokeColorChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)

        if (width <= 4 || height <= 4) {
            return
        }

        // Subtle horizontal mid grid line
        ctx.strokeStyle = gridColor
        ctx.lineWidth = 1
        ctx.beginPath()
        ctx.moveTo(0, Math.round(height * 0.5) + 0.5)
        ctx.lineTo(width, Math.round(height * 0.5) + 0.5)
        ctx.stroke()

        var data = values
        if (!data || data.length < 2) {
            return
        }

        var span = Math.max(0.0001, maxValue - minValue)
        var stepX = width / Math.max(1, data.length - 1)
        var padY = 4
        var usableH = Math.max(1, height - padY * 2)

        function mapY(v) {
            var norm = (v - minValue) / span
            if (norm < 0) norm = 0
            if (norm > 1) norm = 1
            return padY + (1.0 - norm) * usableH
        }

        // Fill polygon
        ctx.beginPath()
        ctx.moveTo(0, height)
        for (var i = 0; i < data.length; ++i) {
            ctx.lineTo(i * stepX, mapY(data[i]))
        }
        ctx.lineTo((data.length - 1) * stepX, height)
        ctx.closePath()
        ctx.fillStyle = Qt.rgba(fillColor.r, fillColor.g, fillColor.b, 0.45)
        ctx.fill()

        // Stroke polyline
        ctx.beginPath()
        for (var j = 0; j < data.length; ++j) {
            var px = j * stepX
            var py = mapY(data[j])
            if (j === 0) ctx.moveTo(px, py)
            else ctx.lineTo(px, py)
        }
        ctx.strokeStyle = strokeColor
        ctx.lineWidth = 2
        ctx.lineJoin = "round"
        ctx.stroke()
    }
}
