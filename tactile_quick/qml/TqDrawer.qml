import QtQuick
import QtQuick.Layouts
import QtQuick.Window

Item {
    id: drawer

    property bool opened: false
    // "right" | "left"
    property string edge: "right"
    property int drawerWidth: 340
    property string title: ""
    property bool modal: true
    property bool dismissable: true
    default property alias contentData: bodySlot.data

    property real _dragOffset: 0
    property bool _dragging: false
    readonly property string _overlayId: "drawer_" + String(drawer)
    readonly property real panelWidth: Math.min(Math.max(220, drawerWidth), Math.max(240, width - 32))
    readonly property real openX: edge === "left" ? 0 : (width - panelWidth)
    readonly property real closedX: edge === "left" ? -panelWidth - 24 : (width + 24)

    signal closed()

    function open() {
        opened = true
    }

    function close() {
        if (opened) {
            opened = false
            closed()
        }
    }

    onOpenedChanged: {
        _dragOffset = 0
        if (opened) {
            var prev = drawer.Window.window ? drawer.Window.activeFocusItem : null
            drawer.z = TqOverlayManager.registerOverlay(_overlayId, drawer, function() {
                if (drawer.dismissable) drawer.close()
            }, 400, prev)
            focusScope.forceActiveFocus()
        } else {
            TqOverlayManager.unregisterOverlay(_overlayId)
        }
    }

    Component.onDestruction: TqOverlayManager.unregisterOverlay(_overlayId)

    visible: opened || panel.opacity > 0.01
    z: 840

    FocusScope {
        id: focusScope
        anchors.fill: parent
        Keys.onEscapePressed: function(event) {
            if (drawer.dismissable) {
                drawer.close()
                event.accepted = true
            }
        }

        Rectangle {
            id: scrim
            anchors.fill: parent
            visible: drawer.modal
            color: TqTheme.overlayScrim
            opacity: drawer.opened ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                enabled: drawer.opened && drawer.modal && drawer.dismissable
                onClicked: drawer.close()
            }
        }

        Rectangle {
            id: panel
            width: drawer.panelWidth
            height: parent.height
            x: (drawer.opened ? drawer.openX : drawer.closedX) + drawer._dragOffset
            y: 0
            color: TqTheme.surface
            opacity: drawer.opened ? 1.0 : 0.0

            Behavior on x {
                enabled: !drawer._dragging
                NumberAnimation { duration: TqMotion.page; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic }
            }

            TqElevation {
                level: drawer.opened ? "lg" : "none"
            }

            Rectangle {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: drawer.edge === "right" ? parent.left : undefined
                anchors.right: drawer.edge === "left" ? parent.right : undefined
                width: 1
                color: TqTheme.outline
            }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    implicitHeight: Math.max(48, TqUiProfile.touchMinHeight + 8)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: drawer.title
                            font.family: TqTheme.fontFamily
                            font.pixelSize: TqTheme.sp(15)
                            font.weight: Font.DemiBold
                            color: TqTheme.textPrimary
                            elide: Text.ElideRight
                        }

                        TqIconButton {
                            iconName: "close"
                            variant: "ghost"
                            onClicked: drawer.close()
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.rightMargin: 44
                        enabled: drawer.dismissable
                        property real startX: 0
                        onPressed: function(mouse) {
                            drawer._dragging = true
                            startX = mouse.x
                        }
                        onPositionChanged: function(mouse) {
                            if (!drawer._dragging) return
                            var dx = mouse.x - startX
                            if (drawer.edge === "right") {
                                drawer._dragOffset = Math.max(0, dx)
                            } else {
                                drawer._dragOffset = Math.min(0, dx)
                            }
                        }
                        onReleased: {
                            drawer._dragging = false
                            if (Math.abs(drawer._dragOffset) > drawer.panelWidth * 0.30) {
                                drawer._dragOffset = 0
                                drawer.close()
                            } else {
                                drawer._dragOffset = 0
                            }
                        }
                        onCanceled: {
                            drawer._dragging = false
                            drawer._dragOffset = 0
                        }
                    }
                }

                TqDivider { Layout.fillWidth: true }

                Item {
                    id: bodySlot
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                }
            }
        }
    }
}
