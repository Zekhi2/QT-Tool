import QtQuick

Item {
    id: split

    property real sidebarWidth: 240
    property real minSidebarWidth: 180
    property real maxSidebarWidth: 360
    property bool resizable: true
    property real inspectorWidth: 300
    property real wideBreakpoint: 1040
    property real compactBreakpoint: 720
    property bool sidebarOpen: false
    property bool inspectorOpen: false

    readonly property string layoutMode: width >= wideBreakpoint
                                         ? "wide"
                                         : (width >= compactBreakpoint ? "medium" : "compact")
    readonly property bool sidebarDocked: layoutMode !== "compact"
    readonly property bool inspectorDocked: layoutMode === "wide"

    property alias sidebarData: sidebarSlot.data
    property alias mainData: mainSlot.data
    property alias inspectorData: inspectorSlot.data
    default property alias contentData: mainSlot.data

    implicitWidth: 960
    implicitHeight: 540

    // Main content pane
    Item {
        id: mainSlot
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        x: split.sidebarDocked ? split.sidebarWidth : 0
        width: Math.max(
                   0,
                   split.width
                   - (split.sidebarDocked ? split.sidebarWidth : 0)
                   - (split.inspectorDocked && split.inspectorOpen ? split.inspectorWidth : 0)
               )
        clip: true
    }

    // Scrim for overlay sidebar / inspector in medium & compact modes
    Rectangle {
        anchors.fill: parent
        z: 20
        visible: opacity > 0.01
        color: TqTheme.overlayScrim
        opacity: ((!split.sidebarDocked && split.sidebarOpen) || (!split.inspectorDocked && split.inspectorOpen))
                 ? 1.0
                 : 0.0
        Behavior on opacity { NumberAnimation { duration: TqMotion.fast; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            enabled: (!split.sidebarDocked && split.sidebarOpen) || (!split.inspectorDocked && split.inspectorOpen)
            onClicked: {
                if (!split.sidebarDocked) split.sidebarOpen = false
                if (!split.inspectorDocked) split.inspectorOpen = false
            }
        }
    }

    // Persistent sidebar host (docked inline or slide-over drawer)
    Rectangle {
        id: sidebarHost
        z: split.sidebarDocked ? 5 : 30
        width: Math.min(split.sidebarWidth, Math.max(180, split.width - 40))
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        x: split.sidebarDocked ? 0 : (split.sidebarOpen ? 0 : -width - 16)
        visible: split.sidebarDocked || split.sidebarOpen || x > -width - 12
        color: TqTheme.surface

        Behavior on x {
            enabled: !split.sidebarDocked
            NumberAnimation { duration: TqMotion.page; easing.type: Easing.OutCubic }
        }

        TqElevation {
            level: (!split.sidebarDocked && split.sidebarOpen) ? "lg" : "none"
        }

        Item {
            id: sidebarSlot
            anchors.fill: parent
            clip: true
        }

        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: 1
            color: TqTheme.divider
        }

        // Draggable splitter handle when docked
        MouseArea {
            visible: split.resizable && split.sidebarDocked
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.rightMargin: -2
            width: 5
            cursorShape: Qt.SplitHCursor
            property real startGlobalX: 0
            property real startW: 0
            onPressed: function(mouse) {
                startGlobalX = mapToItem(split, mouse.x, 0).x
                startW = split.sidebarWidth
            }
            onPositionChanged: function(mouse) {
                var curX = mapToItem(split, mouse.x, 0).x
                var nextW = startW + (curX - startGlobalX)
                split.sidebarWidth = Math.max(split.minSidebarWidth, Math.min(split.maxSidebarWidth, nextW))
            }
        }
    }

    // Persistent inspector host (docked in wide mode, slide-over drawer in medium/compact)
    Rectangle {
        id: inspectorHost
        z: split.inspectorDocked ? 5 : 35
        width: Math.min(split.inspectorWidth, Math.max(220, split.width - 40))
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        x: split.inspectorOpen ? (split.width - width) : (split.width + 16)
        visible: split.inspectorOpen || x < split.width + 12
        color: TqTheme.surface

        Behavior on x {
            NumberAnimation { duration: TqMotion.page; easing.type: Easing.OutCubic }
        }

        TqElevation {
            level: (!split.inspectorDocked && split.inspectorOpen) ? "lg" : "none"
        }

        Rectangle {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            width: 1
            color: TqTheme.divider
        }

        Item {
            id: inspectorSlot
            anchors.fill: parent
            clip: true
        }
    }
}
