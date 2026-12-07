pragma Singleton
import QtQuick

QtObject {
    id: manager

    // Array of { id: string, priority: int, item: Item, prevFocus: Item, closeFn: var }
    property var _entries: []
    property bool keyboardNavActive: false

    readonly property int activeCount: _entries.length
    readonly property bool hasBlockingOverlay: {
        for (var i = 0; i < _entries.length; ++i) {
            if (_entries[i].priority >= 400) return true
        }
        return false
    }

    function markKeyboardNav() {
        if (!keyboardNavActive) keyboardNavActive = true
    }

    function markPointerNav() {
        if (keyboardNavActive) keyboardNavActive = false
    }

    function registerOverlay(id, item, closeFn, priority, prevFocusItem) {
        var prio = priority !== undefined ? priority : 500
        var next = []
        var preservedPrev = prevFocusItem || null
        for (var i = 0; i < _entries.length; ++i) {
            if (_entries[i].id === id) {
                if (!preservedPrev) preservedPrev = _entries[i].prevFocus
            } else {
                next.push(_entries[i])
            }
        }
        next.push({
            id: id,
            priority: prio,
            item: item || null,
            prevFocus: preservedPrev,
            closeFn: closeFn || null
        })
        next.sort(function(a, b) { return a.priority - b.priority })
        _entries = next
        return 800 + prio
    }

    function unregisterOverlay(id) {
        var removed = null
        var next = []
        for (var i = 0; i < _entries.length; ++i) {
            if (_entries[i].id === id) {
                removed = _entries[i]
            } else {
                next.push(_entries[i])
            }
        }
        _entries = next
        if (removed && removed.prevFocus && !hasBlockingOverlay) {
            try {
                if (removed.prevFocus.visible && removed.prevFocus.enabled) {
                    removed.prevFocus.forceActiveFocus()
                }
            } catch (e) {
                // Target may have been destroyed while overlay was open
            }
        }
    }

    function handleEscape() {
        for (var i = _entries.length - 1; i >= 0; --i) {
            var entry = _entries[i]
            if (entry && entry.closeFn) {
                entry.closeFn()
                return true
            }
        }
        return false
    }
}
