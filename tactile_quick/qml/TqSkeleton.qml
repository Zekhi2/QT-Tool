import QtQuick

Item {
    id: skeleton

    // "rect" | "circle" | "text"
    property string shape: "rect"
    property int lines: 1
    property int radius: TqTheme.radiusSm
    property bool animated: true

    readonly property bool _animActive: visible && animated && !TqMotion.reduceAnimations
    property real _sweepProgress: -0.4

    implicitWidth: shape === "circle" ? 40 : 180
    implicitHeight: {
        if (shape === "circle") return implicitWidth
        if (shape === "text") return Math.max(1, lines) * 14 + Math.max(0, lines - 1) * 8
        return 18
    }

    NumberAnimation on _sweepProgress {
        running: skeleton._animActive
        from: -0.4
        to: 1.4
        duration: 1350
        loops: Animation.Infinite
        easing.type: Easing.InOutSine
    }

    Column {
        anchors.fill: parent
        spacing: 8

        Repeater {
            model: skeleton.shape === "text" ? Math.max(1, skeleton.lines) : 1
            delegate: Rectangle {
                id: block
                required property int index
                width: {
                    if (skeleton.shape === "circle") return Math.min(skeleton.width, skeleton.height)
                    if (skeleton.shape === "text" && skeleton.lines > 1 && index === skeleton.lines - 1) {
                        return Math.round(skeleton.width * 0.68)
                    }
                    return skeleton.width
                }
                height: {
                    if (skeleton.shape === "circle") return width
                    if (skeleton.shape === "text") return 14
                    return skeleton.height
                }
                radius: skeleton.shape === "circle" ? width * 0.5 : skeleton.radius
                color: TqTheme.surfaceAlt
                clip: true

                Rectangle {
                    visible: skeleton._animActive
                    width: Math.max(48, Math.round(block.width * 0.45))
                    height: block.height
                    x: Math.round(skeleton._sweepProgress * (block.width + width) - width)
                    rotation: 0
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: TqTheme.darkMode ? "#16FFFFFF" : "#66FFFFFF" }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }
            }
        }
    }
}
