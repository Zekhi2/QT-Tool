pragma Singleton
import QtQuick

QtObject {
    id: profile

    property bool embedded: false
    property bool softwareRenderer: false

    readonly property bool hasHover: !embedded
    readonly property bool touchOnly: embedded
    readonly property int touchMinHeight: embedded ? 44 : 34
    readonly property int touchIconSize: embedded ? 44 : 32
    readonly property int spacingUnit: embedded ? 12 : 10
}
