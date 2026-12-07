import QtQuick

Item {
    id: root

    // "none" | "sm" | "md" | "lg"
    property string level: "md"
    property real strength: TqTheme.darkMode ? 1.0 : 0.72

    readonly property bool isLarge: level === "lg"
    readonly property int spread: level === "lg" ? 18 : (level === "sm" ? 8 : 12)
    readonly property int yShift: level === "lg" ? 4 : (level === "sm" ? 1 : 2)
    readonly property int sliceBorder: isLarge ? 36 : 24

    visible: level !== "none" && strength > 0.01
    z: -1
    anchors.fill: parent
    anchors.leftMargin: -spread
    anchors.rightMargin: -spread
    anchors.topMargin: -spread + yShift
    anchors.bottomMargin: -spread - yShift

    BorderImage {
        anchors.fill: parent
        source: root.isLarge
                ? Qt.resolvedUrl("assets/shadow_lg.png")
                : Qt.resolvedUrl("assets/shadow_md.png")
        border.left: root.sliceBorder
        border.right: root.sliceBorder
        border.top: root.sliceBorder
        border.bottom: root.sliceBorder
        horizontalTileMode: BorderImage.Stretch
        verticalTileMode: BorderImage.Stretch
        opacity: root.level === "sm" ? root.strength * 0.65 : root.strength
    }
}
