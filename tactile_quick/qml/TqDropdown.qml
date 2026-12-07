import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T

T.AbstractButton {
    id: control

    // Array of string OR { label: string, value: any }
    property var items: []
    property int currentIndex: 0
    property var menuHost: null
    property bool _waiting: false

    readonly property var currentItem: (currentIndex >= 0 && currentIndex < items.length) ? items[currentIndex] : null
    readonly property string currentLabel: {
        if (!currentItem) return ""
        return typeof currentItem === "string" ? currentItem : (currentItem.label || "")
    }
    readonly property var currentValue: {
        if (!currentItem) return undefined
        return (typeof currentItem === "object" && currentItem.value !== undefined) ? currentItem.value : currentLabel
    }

    signal activated(int index, var value)

    Accessible.role: Accessible.ComboBox
    Accessible.name: currentLabel

    hoverEnabled: TqUiProfile.hasHover
    implicitHeight: TqUiProfile.touchMinHeight
    implicitWidth: 160

    Keys.onPressed: TqOverlayManager.markKeyboardNav()
    onPressed: {
        TqOverlayManager.markPointerNav()
        ripple.trigger(pressX, pressY)
    }
    onReleased: ripple.release()
    onCanceled: ripple.release()
    onClicked: {
        if (!menuHost || items.length === 0) return
        var built = []
        for (var i = 0; i < items.length; ++i) {
            var it = items[i]
            var lbl = typeof it === "string" ? it : (it.label || "")
            var val = (typeof it === "object" && it.value !== undefined) ? it.value : lbl
            built.push({
                label: lbl,
                value: i,
                checked: i === currentIndex
            })
        }
        menuHost.items = built
        menuHost.footerText = ""
        menuHost.menuWidth = Math.max(150, Math.round(control.width))
        _waiting = true
        var pt = control.mapToItem(menuHost, 0, control.height + 4)
        menuHost.openAt(pt.x, pt.y)
    }

    Connections {
        target: control.menuHost
        enabled: control._waiting
        function onItemTriggered(val, idx) {
            control._waiting = false
            if (typeof val === "number" && val >= 0 && val < control.items.length) {
                control.currentIndex = val
                control.activated(val, control.currentValue)
            }
        }
        function onOpenedChanged() {
            if (control.menuHost && !control.menuHost.opened) {
                control._waiting = false
            }
        }
    }

    background: Rectangle {
        radius: TqTheme.radiusMd
        color: {
            if (!control.enabled) return TqTheme.surfaceAlt
            if (control.down) return TqTheme.surfacePressed
            if (control.hovered && TqUiProfile.hasHover) return TqTheme.surfaceHover
            return TqTheme.surfaceAlt
        }
        border.width: control._waiting ? 2 : 1
        border.color: control._waiting ? TqTheme.accent : TqTheme.outline

        Behavior on border.color { ColorAnimation { duration: TqMotion.fast } }
        Behavior on color { ColorAnimation { duration: TqMotion.fast } }

        TqRipple {
            id: ripple
            anchors.fill: parent
        }

        TqFocusRing {
            target: control
        }
    }

    contentItem: RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 10
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: control.currentLabel
            font.family: TqTheme.fontFamily
            font.pixelSize: TqTheme.sp(13)
            color: control.enabled ? TqTheme.textPrimary : TqTheme.textDisabled
            elide: Text.ElideRight
        }

        TqIcon {
            name: "chevron-down"
            size: TqTheme.sp(15)
            color: TqTheme.textMuted
            rotation: control._waiting ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: TqMotion.normal; easing.type: Easing.OutCubic } }
        }
    }
}
