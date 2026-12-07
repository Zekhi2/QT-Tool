import QtQuick
import QtTest
import TactileQuick

Item {
    id: root
    width: 560
    height: 440

    TqButton {
        id: bgBtn
        x: 20
        y: 20
        text: "Background"
        focus: true
    }

    TqButton {
        id: bgBtn2
        x: 130
        y: 20
        text: "Background2"
    }

    Component {
        id: modalComp
        Column {
            spacing: 8
            TqInputField {
                id: modalInput
                width: 260
                label: "Draft"
                text: "hello"
            }
            TqButton {
                id: modalOkBtn
                text: "Save"
            }
        }
    }

    TqPopupMenu {
        id: menu
        anchors.fill: parent
        items: [
            { label: "Action A", value: "a" },
            { label: "Action B", value: "b" }
        ]
    }

    TqLayerStack {
        id: stack
        anchors.fill: parent
    }

    TqDrawer {
        id: drawer
        anchors.fill: parent
        title: "Details"
        Item { width: 100; height: 40 }
    }

    TqBottomSheet {
        id: sheet
        anchors.fill: parent
        title: "Actions"
        Item { width: 100; height: 40 }
    }

    TestCase {
        name: "OverlaysAndFocus"
        when: windowShown

        function test_esc_priority_chain() {
            stack.push("Modal", modalComp, {}, 340)
            tryCompare(stack, "active", true)

            menu.openAt(40, 40)
            tryCompare(menu, "opened", true)

            // First Esc must close PopupMenu while keeping LayerStack open
            keyClick(Qt.Key_Escape)
            tryCompare(menu, "opened", false)
            compare(stack.active, true)

            // Second Esc closes LayerStack
            keyClick(Qt.Key_Escape)
            tryCompare(stack, "active", false)
        }

        function test_layer_stack_tab_focus_trap() {
            bgBtn.forceActiveFocus()
            verify(bgBtn.activeFocus)

            stack.push("Modal", modalComp, {}, 340)
            tryCompare(stack, "active", true)

            for (var i = 0; i < 6; ++i) {
                keyClick(Qt.Key_Tab)
                verify(!bgBtn.activeFocus)
                verify(!bgBtn2.activeFocus)
            }

            stack.close()
            tryCompare(stack, "active", false)
        }

        function test_drawer_and_bottom_sheet_esc() {
            drawer.open()
            tryCompare(drawer, "opened", true)
            keyClick(Qt.Key_Escape)
            tryCompare(drawer, "opened", false)

            sheet.open()
            tryCompare(sheet, "opened", true)
            keyClick(Qt.Key_Escape)
            tryCompare(sheet, "opened", false)
        }
    }
}
