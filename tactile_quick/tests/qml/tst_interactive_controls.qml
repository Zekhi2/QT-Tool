import QtQuick
import QtTest
import TactileQuick

Item {
    id: root
    width: 600
    height: 640

    function findButtonByText(parentItem, txt) {
        if (!parentItem) return null
        if (parentItem.clicked !== undefined && parentItem.text !== undefined && parentItem.text === txt && parentItem.visible) {
            return parentItem
        }
        var kids = parentItem.children
        for (var i = 0; i < kids.length; ++i) {
            var found = findButtonByText(kids[i], txt)
            if (found) return found
        }
        return null
    }

    function findByObjectName(parentItem, objName) {
        if (!parentItem) return null
        if (parentItem.objectName === objName && parentItem.visible) {
            return parentItem
        }
        var kids = parentItem.children
        for (var i = 0; i < kids.length; ++i) {
            var found = findByObjectName(kids[i], objName)
            if (found) return found
        }
        return null
    }

    function findHeaderButtonForText(parentItem, txt) {
        if (!parentItem) return null
        if (parentItem.text !== undefined && parentItem.text === txt && parentItem.visible) {
            var cur = parentItem.parent
            while (cur && cur !== table) {
                if (cur.clicked !== undefined) return cur
                cur = cur.parent
            }
        }
        var kids = parentItem.children
        for (var i = 0; i < kids.length; ++i) {
            var found = findHeaderButtonForText(kids[i], txt)
            if (found) return found
        }
        return null
    }

    TqTable {
        id: table
        x: 16
        y: 12
        width: 520
        height: 180
        multiSelect: true
        batchActions: [{ id: "ack", label: "确认", tone: "primary" }]
        columns: [
            { key: "node", title: "Node", width: 120 },
            { key: "val", title: "Val", width: 120 }
        ]
        rows: [
            { node: "can0", val: 20 },
            { node: "uart1", val: 10 },
            { node: "eth0", val: 30 }
        ]
    }

    TqReorderList {
        id: reorder
        x: 16
        y: 204
        width: 320
        items: [
            { title: "Alpha", subtitle: "1" },
            { title: "Beta", subtitle: "2" },
            { title: "Gamma", subtitle: "3" }
        ]
    }

    ListModel {
        id: streamModel
        ListElement { title: "M1" }
        ListElement { title: "M2" }
        ListElement { title: "M3" }
        ListElement { title: "M4" }
        ListElement { title: "M5" }
        ListElement { title: "M6" }
    }

    TqStreamListView {
        id: stream
        x: 16
        y: 410
        width: 320
        height: 120
        stickEdge: "bottom"
        model: streamModel
        delegate: Item {
            required property string title
            width: 320
            height: 36
            Text { text: title }
        }
    }

    TqToastHost {
        id: toastHost
        anchors.fill: parent
    }

    SignalSpy { id: batchSpy; target: table; signalName: "batchActionTriggered" }
    SignalSpy { id: reorderSpy; target: reorder; signalName: "reordered" }
    SignalSpy { id: toastSpy; target: toastHost; signalName: "actionTriggered" }

    TestCase {
        name: "InteractiveControls"
        when: windowShown

        function test_table_sort_multiselect_and_batch_action() {
            var valHdr = root.findHeaderButtonForText(table, "Val")
            verify(valHdr !== null)
            mouseClick(valHdr)
            tryCompare(table, "sortKey", "val")
            compare(table.sortAsc, true)
            compare(table.displayRows[0].node, "uart1")

            // Click row 0 and row 1 to multi-select
            mouseClick(table, 225, 56)
            mouseClick(table, 225, 96)
            tryCompare(table.selectedRows, "length", 2)

            var ackBtn = null
            tryVerify(function() {
                ackBtn = root.findButtonByText(table, "确认")
                return ackBtn !== null
            })
            mouseClick(ackBtn)
            compare(batchSpy.count, 1)
            compare(batchSpy.signalArguments[0][0], "ack")
            compare(batchSpy.signalArguments[0][1].length, 2)
        }

        function test_reorder_list_drag() {
            reorderSpy.clear()
            mousePress(reorder, 20, 25)
            wait(25)
            mouseMove(reorder, 20, 42)
            wait(25)
            mouseMove(reorder, 20, 66)
            wait(25)
            mouseMove(reorder, 20, 95)
            wait(25)
            mouseRelease(reorder, 20, 95)
            tryCompare(reorderSpy, "count", 1)
            compare(reorder.items[1].title, "Alpha")
        }

        function test_stream_listview_unread_and_jump() {
            stream.scrollToLatest(false)
            tryCompare(stream, "stickyBottom", true)

            stream.listView.contentY = 0
            tryCompare(stream, "stickyBottom", false)

            streamModel.append({ title: "M7" })
            tryCompare(stream, "unreadCount", 1)

            var jumpBtn = null
            tryVerify(function() {
                jumpBtn = root.findByObjectName(stream, "streamJumpButton")
                return jumpBtn !== null
            })
            mouseClick(jumpBtn)
            tryCompare(stream, "stickyBottom", true)
            compare(stream.unreadCount, 0)
        }

        function test_toast_action_trigger() {
            toastSpy.clear()
            toastHost.show("Archived", "ok", 4000, "Undo", "undo_op")
            var undoBtn = null
            for (var t = 0; t < 15 && !undoBtn; ++t) {
                wait(30)
                undoBtn = root.findButtonByText(toastHost, "Undo")
            }
            verify(undoBtn !== null)
            mouseClick(undoBtn)
            compare(toastSpy.count, 1)
            compare(toastSpy.signalArguments[0][0], "undo_op")
        }
    }
}
