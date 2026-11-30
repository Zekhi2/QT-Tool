pragma Singleton
import QtQuick

QtObject {
    id: motion

    property bool reduceAnimations: false

    readonly property int fast: reduceAnimations ? 0 : 80
    readonly property int normal: reduceAnimations ? 0 : 150
    readonly property int gentle: reduceAnimations ? 0 : 220
    readonly property int page: reduceAnimations ? 0 : 190
    readonly property int rippleExpand: reduceAnimations ? 0 : 240
    readonly property int rippleFade: reduceAnimations ? 0 : 200
    readonly property int toastEnter: reduceAnimations ? 0 : 180
    readonly property int toastExit: reduceAnimations ? 0 : 140
}
