import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Templates as T

ColumnLayout {
    id: root

    property string label: ""
    property alias text: area.text
    property alias placeholderText: area.placeholderText
    property string errorText: ""
    property bool monospace: false
    property bool floatingLabel: true
    property color labelBackground: area.activeFocus ? TqTheme.surface : TqTheme.surfaceAlt
    property int minLines: 2
    property int maxLines: 6
    property int maxLength: 0
    property bool submitOnCtrlEnter: true
    property real _shakeX: 0

    readonly property bool isFloated: area.activeFocus
                                      || area.text.length > 0
                                      || area.placeholderText.length > 0
    readonly property int _linePx: Math.max(18, Math.ceil(area.font.pixelSize * 1.45))
    readonly property int _minBoxHeight: Math.max(48, minLines * _linePx + 18)
    readonly property int _maxBoxHeight: Math.max(_minBoxHeight, maxLines * _linePx + 18)

    signal textEdited(string text)
    signal submitted()

    function shake() {
        if (TqMotion.reduceAnimations) return
        shakeAnim.restart()
    }

    spacing: 4

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: root; property: "_shakeX"; to: -6; duration: 45; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "_shakeX"; to: 6; duration: 55; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "_shakeX"; to: -4; duration: 50; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "_shakeX"; to: 4; duration: 45; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root; property: "_shakeX"; to: 0; duration: 45; easing.type: Easing.OutCubic }
    }

    Text {
        visible: !root.floatingLabel && root.label.length > 0
        text: root.label
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(12)
        font.weight: Font.Medium
        color: root.errorText.length > 0 ? TqTheme.danger : TqTheme.textMuted
        Behavior on color { ColorAnimation { duration: TqMotion.fast } }
    }

    Item {
        Layout.fillWidth: true
        Layout.topMargin: (root.floatingLabel && root.label.length > 0) ? 7 : 0
        implicitWidth: 260
        implicitHeight: box.implicitHeight
        transform: Translate { x: root._shakeX }

        Rectangle {
            id: box
            anchors.fill: parent
            implicitHeight: Math.max(root._minBoxHeight, Math.min(root._maxBoxHeight, area.contentHeight + 20))
            radius: TqTheme.radiusMd
            color: area.activeFocus ? TqTheme.surface : TqTheme.surfaceAlt
            border.width: area.activeFocus ? 2 : 1
            border.color: root.errorText.length > 0
                          ? TqTheme.danger
                          : (area.activeFocus ? TqTheme.accent : TqTheme.outline)

            Behavior on implicitHeight { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
            Behavior on border.color { ColorAnimation { duration: TqMotion.fast } }
            Behavior on color { ColorAnimation { duration: TqMotion.fast } }

            Flickable {
                id: flick
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                anchors.topMargin: 8
                anchors.bottomMargin: root.maxLength > 0 ? 20 : 8
                clip: true
                contentWidth: width
                contentHeight: area.contentHeight
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: TqScrollBar {}

                T.TextArea {
                    id: area
                    width: flick.width
                    height: Math.max(flick.height, contentHeight)
                    hoverEnabled: TqUiProfile.hasHover
                    wrapMode: TextEdit.Wrap
                    selectByMouse: !TqUiProfile.touchOnly
                    font.family: root.monospace ? TqTheme.monoFontFamily : TqTheme.fontFamily
                    font.pixelSize: TqTheme.sp(13)
                    color: root.enabled ? TqTheme.textPrimary : TqTheme.textDisabled
                    placeholderTextColor: TqTheme.textMuted
                    selectionColor: TqTheme.selectionBg
                    selectedTextColor: TqTheme.selectionText
                    background: null

                    onTextChanged: {
                        if (root.maxLength > 0 && text.length > root.maxLength) {
                            var cursor = cursorPosition
                            text = text.slice(0, root.maxLength)
                            cursorPosition = Math.min(cursor, text.length)
                        }
                        if (activeFocus) {
                            root.textEdited(text)
                        }
                    }

                    onCursorRectangleChanged: {
                        if (cursorRectangle.y < flick.contentY) {
                            flick.contentY = cursorRectangle.y
                        } else if (cursorRectangle.y + cursorRectangle.height > flick.contentY + flick.height) {
                            flick.contentY = cursorRectangle.y + cursorRectangle.height - flick.height
                        }
                    }

                    Keys.onPressed: function(event) {
                        if (root.submitOnCtrlEnter
                            && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                            && (event.modifiers & Qt.ControlModifier)) {
                            event.accepted = true
                            root.submitted()
                        }
                    }
                }
            }

            Text {
                visible: root.maxLength > 0
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 10
                anchors.bottomMargin: 4
                text: String(area.text.length) + " / " + String(root.maxLength)
                font.family: TqTheme.monoFontFamily
                font.pixelSize: TqTheme.sp(11)
                color: area.text.length >= root.maxLength ? TqTheme.warn : TqTheme.textMuted
            }
        }

        Rectangle {
            visible: root.floatingLabel && root.label.length > 0
            x: 10
            y: root.isFloated ? -Math.round(height * 0.5) : 10
            width: floatLbl.implicitWidth + 8
            height: floatLbl.implicitHeight + 2
            radius: 3
            color: root.isFloated ? root.labelBackground : "transparent"

            Behavior on y { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: TqMotion.fast } }

            Text {
                id: floatLbl
                anchors.centerIn: parent
                text: root.label
                font.family: TqTheme.fontFamily
                font.pixelSize: root.isFloated ? TqTheme.sp(11) : TqTheme.sp(13)
                font.weight: root.isFloated ? Font.Medium : Font.Normal
                color: {
                    if (root.errorText.length > 0) return TqTheme.danger
                    if (area.activeFocus) return TqTheme.accent
                    return TqTheme.textMuted
                }

                Behavior on font.pixelSize { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: TqMotion.fast } }
            }
        }
    }

    Text {
        visible: root.errorText.length > 0
        text: root.errorText
        font.family: TqTheme.fontFamily
        font.pixelSize: TqTheme.sp(12)
        color: TqTheme.danger
        elide: Text.ElideRight
        Layout.fillWidth: true
    }
}
