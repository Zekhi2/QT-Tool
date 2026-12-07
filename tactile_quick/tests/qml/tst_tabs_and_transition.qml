import QtQuick
import QtTest
import TactileQuick

Item {
    id: root
    width: 520
    height: 380

    function findTextNode(parentItem, targetText) {
        if (!parentItem) return null
        if (parentItem.text !== undefined && parentItem.text === targetText && parentItem.visible) {
            return parentItem
        }
        var kids = parentItem.children
        for (var i = 0; i < kids.length; ++i) {
            var found = findTextNode(kids[i], targetText)
            if (found) return found
        }
        return null
    }

    function findTabButtonAncestor(node, stopAt) {
        var cur = node ? node.parent : null
        while (cur && cur !== stopAt) {
            if (cur.clicked !== undefined && cur.width >= 40 && cur.height >= 24) {
                return cur
            }
            cur = cur.parent
        }
        return null
    }

    TqFolderTabs {
        id: folderTabs
        x: 16
        y: 12
        items: ["ALL", "INFO", "WARN", "ERROR"]
        currentIndex: 0
    }

    TqPillTabs {
        id: pillTabs
        x: 16
        y: 64
        items: [
            { label: "ALL", tone: "accent" },
            { label: "WARN", tone: "warn" },
            { label: "ERROR", tone: "danger" }
        ]
        currentIndex: 0
    }

    TqPageTransition {
        id: pageTrans
        x: 16
        y: 120
        width: 400
        height: 240
        currentIndex: 0

        Rectangle { id: p0; color: TqTheme.surface }
        Rectangle { id: p1; color: TqTheme.surfaceAlt }
    }

    SignalSpy {
        id: folderSpy
        target: folderTabs
        signalName: "tabActivated"
    }

    SignalSpy {
        id: backSpy
        target: pageTrans
        signalName: "interactiveBackTriggered"
    }

    TestCase {
        name: "TabsAndTransition"
        when: windowShown

        function test_initial_page0_visible() {
            verify(p0.visible)
            verify(!p1.visible)
        }

        function test_folder_and_pill_tabs_centering_and_no_shift() {
            var errTxt = root.findTextNode(folderTabs, "ERROR")
            verify(errTxt !== null)
            var errBtn = root.findTabButtonAncestor(errTxt, folderTabs)
            verify(errBtn !== null)

            var beforeX = errBtn.x
            var txtCenter = errTxt.mapToItem(errBtn, errTxt.width * 0.5, errTxt.height * 0.5)
            verify(Math.abs(txtCenter.x - errBtn.width * 0.5) <= 2.5)
            verify(Math.abs(txtCenter.y - errBtn.height * 0.5) <= 2.5)

            mouseClick(errBtn)
            tryCompare(folderTabs, "currentIndex", 3)
            compare(folderSpy.count, 1)
            verify(Math.abs(errBtn.x - beforeX) <= 1.0)

            var txtCenterAfter = errTxt.mapToItem(errBtn, errTxt.width * 0.5, errTxt.height * 0.5)
            verify(Math.abs(txtCenterAfter.x - errBtn.width * 0.5) <= 2.5)

            var pillErrTxt = root.findTextNode(pillTabs, "ERROR")
            verify(pillErrTxt !== null)
            var pillErrBtn = root.findTabButtonAncestor(pillErrTxt, pillTabs)
            verify(pillErrBtn !== null)
            var pillCenter = pillErrTxt.mapToItem(pillErrBtn, pillErrTxt.width * 0.5, 0)
            verify(Math.abs(pillCenter.x - pillErrBtn.width * 0.5) <= 2.5)

            mouseClick(pillErrBtn)
            tryCompare(pillTabs, "currentIndex", 2)
        }

        function test_edge_swipe_cancel_and_commit() {
            pageTrans.currentIndex = 1
            tryCompare(p0, "visible", false)
            tryCompare(p1, "x", 0)
            backSpy.clear()

            // Short drag (< 30% of 400px, slow enough to stay below velocity threshold) should snap back
            mousePress(pageTrans, 10, 120)
            wait(120)
            mouseMove(pageTrans, 45, 120)
            wait(120)
            mouseRelease(pageTrans, 45, 120)
            tryCompare(p1, "x", 0)
            compare(pageTrans.currentIndex, 1)
            compare(backSpy.count, 0)

            // Long drag (> 30% of 400px) should commit back to page 0
            mousePress(pageTrans, 10, 120)
            wait(60)
            mouseMove(pageTrans, 190, 120)
            wait(60)
            mouseRelease(pageTrans, 190, 120)
            tryCompare(pageTrans, "currentIndex", 0)
            compare(backSpy.count, 1)
            compare(backSpy.signalArguments[0][0], 0)
        }
    }
}
