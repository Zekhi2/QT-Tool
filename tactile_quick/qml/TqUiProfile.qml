pragma Singleton
import QtQuick

QtObject {
    id: profile

    property bool embedded: false
    property bool softwareRenderer: false

    readonly property bool hasHover: !embedded
    readonly property bool touchOnly: embedded
    readonly property int touchMinHeight: {
        var base = embedded ? 44 : 34
        return Math.max(base, TqTheme.sp(base))
    }
    readonly property int touchIconSize: {
        var base = embedded ? 44 : 32
        return Math.max(base, TqTheme.sp(base))
    }
    readonly property int spacingUnit: embedded ? 12 : 10
}
