import QtQuick
import QtQuick.Layouts
import QtQuick.Window

Item {
    id: sheet

    property bool opened: false
    property string title: ""
    property int sheetHeight: 320
    property real maxHeightRatio: 0.85
    property bool dismissable: true
    default property alias contentData: bodySlot.data

    property real _dragOffsetY: 0
    property bool _dragging: false
    readonly property string _overlayId: "bottom_sheet_" + String(sheet)
    readonly property real clampedHeight: Math.min(Math.max(180, sheetHeight), Math.max(200, height * maxHeightRatio))
    readonly property real openY: height - clampedHeight
    readonly property real closedY: height + 24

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
        _dragOffsetY = 0
        if (opened) {
            var prev = sheet.Window.window ? sheet.Window.activeFocusItem : null
            sheet.z = TqOverlayManager.registerOverlay(_overlayId, sheet, function() {
                if (sheet.dismissable) sheet.close()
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
            if (sheet.dismissable) {
                sheet.close()
                event.accepted = true
            }
        }

        Rectangle {
            anchors.fill: parent
            color: TqTheme.overlayScrim
            opacity: sheet.opened ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                enabled: sheet.opened && sheet.dismissable
                onClicked: sheet.close()
            }
        }

        Rectangle {
            id: panel
            width: Math.min(parent.width, 640)
            height: sheet.clampedHeight + 16
            anchors.horizontalCenter: parent.horizontalCenter
            y: (sheet.opened ? sheet.openY : sheet.closedY) + sheet._dragOffsetY
            radius: TqTheme.radiusLg
            color: TqTheme.surface
            border.width: 1
            border.color: TqTheme.outline
            opacity: sheet.opened ? 1.0 : 0.0

            Behavior on y {
                enabled: !sheet._dragging
                NumberAnimation { duration: TqMotion.page; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic }
            }

            TqElevation {
                level: sheet.opened ? "lg" : "none"
            }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.bottomMargin: 16
                spacing: 0

                Item {
                    id: handleHeader
                    Layout.fillWidth: true
                    implicitHeight: sheet.title.length > 0 ? 52 : 28

                    MouseArea {
                        anchors.fill: parent
                        enabled: sheet.dismissable
                        property real startGlobalY: 0
                        onPressed: function(mouse) {
                            sheet._dragging = true
                            startGlobalY = handleHeader.mapToItem(sheet, 0, mouse.y).y
                        }
                        onPositionChanged: function(mouse) {
                            if (!sheet._dragging) return
                            var curY = handleHeader.mapToItem(sheet, 0, mouse.y).y
                            sheet._dragOffsetY = Math.max(0, curY - startGlobalY)
                        }
                        onReleased: {
                            sheet._dragging = false
                            if (sheet._dragOffsetY > sheet.clampedHeight * 0.30) {
                                sheet._dragOffsetY = 0
                                sheet.close()
                            } else {
                                sheet._dragOffsetY = 0
                            }
                        }
                        onCanceled: {
                            sheet._dragging = false
                            sheet._dragOffsetY = 0
                        }
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: 8
                        width: 36
                        height: 4
                        radius: 2
                        color: TqTheme.outline
                    }

                    RowLayout {
                        visible: sheet.title.length > 0
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 16
                        anchors.rightMargin: 10
                        anchors.bottomMargin: 6
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: sheet.title
                            font.family: TqTheme.fontFamily
                            font.pixelSize: TqTheme.sp(15)
                            font.weight: Font.DemiBold
                            color: TqTheme.textPrimary
                            elide: Text.ElideRight
                        }

                        TqIconButton {
                            iconName: "close"
                            variant: "ghost"
                            onClicked: sheet.close()
                        }
                    }
                }

                TqDivider {
                    visible: sheet.title.length > 0
                    Layout.fillWidth: true
                }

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
