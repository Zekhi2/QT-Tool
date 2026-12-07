import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

Item {
    id: root

    // Array of { id: string, label?: string, iconName?: string, tone?: "neutral"|"accent"|"warn"|"danger" }
    property var leftActions: []
    property var rightActions: []
    property int actionWidth: 70
    property real offsetX: 0
    property bool _dragging: false
    default property alias contentData: contentSlot.data

    readonly property real maxLeftReveal: (leftActions ? leftActions.length : 0) * actionWidth
    readonly property real maxRightReveal: (rightActions ? rightActions.length : 0) * actionWidth

    signal actionTriggered(string actionId)

    implicitWidth: 320
    implicitHeight: Math.max(54, contentSlot.implicitHeight)
    clip: true

    function closeActions() {
        offsetX = 0
    }

    function toneColor(tone) {
        if (tone === "danger") return TqTheme.danger
        if (tone === "warn") return TqTheme.warn
        if (tone === "accent") return TqTheme.accent
        return TqTheme.surfaceHover
    }

    function toneTextColor(tone) {
        if (tone === "danger" || tone === "warn" || tone === "accent") return TqTheme.accentText
        return TqTheme.textPrimary
    }

    // Left revealed actions
    Row {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        visible: root.offsetX > 1

        Repeater {
            model: root.leftActions
            delegate: T.AbstractButton {
                required property var modelData
                width: root.actionWidth
                height: root.height
                onClicked: {
                    var aid = modelData.id || modelData.label || ""
                    root.closeActions()
                    root.actionTriggered(aid)
                }
                background: Rectangle {
                    color: root.toneColor(modelData.tone || "accent")
                }
                contentItem: Item {
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2
                        TqIcon {
                            visible: !!(modelData.iconName && modelData.iconName.length > 0)
                            Layout.alignment: Qt.AlignHCenter
                            name: modelData.iconName || ""
                            size: TqTheme.sp(16)
                            color: root.toneTextColor(modelData.tone || "accent")
                        }
                        Text {
                            visible: !!(modelData.label && modelData.label.length > 0)
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.label || ""
                            font.family: TqTheme.fontFamily
                            font.pixelSize: TqTheme.sp(11)
                            font.weight: Font.Medium
                            color: root.toneTextColor(modelData.tone || "accent")
                        }
                    }
                }
            }
        }
    }

    // Right revealed actions
    Row {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        visible: root.offsetX < -1

        Repeater {
            model: root.rightActions
            delegate: T.AbstractButton {
                required property var modelData
                width: root.actionWidth
                height: root.height
                onClicked: {
                    var aid = modelData.id || modelData.label || ""
                    root.closeActions()
                    root.actionTriggered(aid)
                }
                background: Rectangle {
                    color: root.toneColor(modelData.tone || "danger")
                }
                contentItem: Item {
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2
                        TqIcon {
                            visible: !!(modelData.iconName && modelData.iconName.length > 0)
                            Layout.alignment: Qt.AlignHCenter
                            name: modelData.iconName || ""
                            size: TqTheme.sp(16)
                            color: root.toneTextColor(modelData.tone || "danger")
                        }
                        Text {
                            visible: !!(modelData.label && modelData.label.length > 0)
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.label || ""
                            font.family: TqTheme.fontFamily
                            font.pixelSize: TqTheme.sp(11)
                            font.weight: Font.Medium
                            color: root.toneTextColor(modelData.tone || "danger")
                        }
                    }
                }
            }
        }
    }

    // Foreground draggable container
    Rectangle {
        id: card
        width: root.width
        height: root.height
        x: root.offsetX
        color: TqTheme.surface

        Behavior on x {
            enabled: !root._dragging
            NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic }
        }

        Item {
            id: contentSlot
            anchors.fill: parent
        }

        DragHandler {
            id: swipeDrag
            target: null
            yAxis.enabled: false
            property real startOffset: 0
            onActiveChanged: {
                if (active) {
                    startOffset = root.offsetX
                    root._dragging = true
                } else {
                    root._dragging = false
                    if (root.offsetX > root.maxLeftReveal * 0.45 && root.maxLeftReveal > 0) {
                        root.offsetX = root.maxLeftReveal
                    } else if (root.offsetX < -root.maxRightReveal * 0.45 && root.maxRightReveal > 0) {
                        root.offsetX = -root.maxRightReveal
                    } else {
                        root.offsetX = 0
                    }
                }
            }
            onTranslationChanged: {
                if (!active) return
                var raw = startOffset + translation.x
                root.offsetX = Math.max(-root.maxRightReveal, Math.min(root.maxLeftReveal, raw))
            }
        }

        TapHandler {
            enabled: Math.abs(root.offsetX) > 2
            onTapped: root.offsetX = 0
        }
    }
}
