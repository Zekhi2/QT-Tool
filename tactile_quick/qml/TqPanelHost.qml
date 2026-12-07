import QtQuick
import QtQuick.Layouts
import QtQuick.Window

Item {
    id: host

    property string title: ""
    property Component contentComponent: null
    property var contentProps: ({})
    property int panelWidth: 520
    property int panelHeight: 420
    property bool detached: !TqUiProfile.embedded
    property var layerStack: null

    property var _windowInstance: null
    property bool _inStackOpen: false
    property int _pushedDepth: 0
    property var _activeProps: ({})

    readonly property bool opened: _windowInstance !== null || _inStackOpen

    signal closed()

    function _mergedProps(overrideProps) {
        var out = {}
        if (contentProps) {
            for (var k in contentProps) out[k] = contentProps[k]
        }
        if (overrideProps) {
            for (var j in overrideProps) out[j] = overrideProps[j]
        }
        return out
    }

    function open(overrideProps) {
        if (!TqUiProfile.embedded && detached) {
            openDetached(overrideProps)
        } else {
            openInStack(overrideProps)
        }
    }

    function openDetached(overrideProps) {
        close()
        if (!contentComponent) return
        _activeProps = _mergedProps(overrideProps)
        var win = detachedWindowComp.createObject(null, {
            panelHost: host,
            panelTitle: title,
            panelWidth: panelWidth,
            panelHeight: panelHeight,
            contentComp: contentComponent,
            contentProps: _activeProps
        })
        if (win) {
            _windowInstance = win
            win.show()
        }
    }

    function openInStack(overrideProps) {
        close()
        if (!contentComponent || !layerStack) return
        _activeProps = _mergedProps(overrideProps)
        var stackProps = Object.assign({}, _activeProps)
        stackProps.panelHost = host
        layerStack.push(title, contentComponent, stackProps, panelWidth)
        _pushedDepth = layerStack.depth
        _inStackOpen = true
    }

    function close() {
        if (_windowInstance) {
            var w = _windowInstance
            _windowInstance = null
            w.close()
            w.destroy()
            closed()
        }
        if (_inStackOpen) {
            _inStackOpen = false
            if (layerStack && layerStack.depth >= _pushedDepth && _pushedDepth > 0) {
                layerStack.pop()
            }
            _pushedDepth = 0
            closed()
        }
    }

    function toggleDetach() {
        if (TqUiProfile.embedded) return
        var wasDetached = _windowInstance !== null
        var preserved = _activeProps
        detached = !wasDetached
        if (wasDetached && layerStack) {
            openInStack(preserved)
        } else {
            openDetached(preserved)
        }
    }

    Component.onDestruction: {
        if (_windowInstance) {
            _windowInstance.close()
            _windowInstance.destroy()
            _windowInstance = null
        }
    }

    Connections {
        target: host.layerStack
        enabled: host._inStackOpen && host.layerStack !== null
        function onDepthChanged() {
            if (host.layerStack.depth < host._pushedDepth) {
                host._inStackOpen = false
                host._pushedDepth = 0
                host.closed()
            }
        }
    }

    Component {
        id: detachedWindowComp

        Window {
            id: subWin
            property var panelHost: null
            property string panelTitle: ""
            property int panelWidth: 520
            property int panelHeight: 420
            property Component contentComp: null
            property var contentProps: ({})

            width: panelWidth
            height: panelHeight
            minimumWidth: 360
            minimumHeight: 280
            title: panelTitle
            color: TqTheme.canvas
            flags: Qt.Window | Qt.FramelessWindowHint | Qt.WindowSystemMenuHint | Qt.WindowMinimizeButtonHint | Qt.WindowMaximizeButtonHint

            onClosing: {
                if (panelHost && panelHost._windowInstance === subWin) {
                    panelHost._windowInstance = null
                    panelHost.closed()
                    subWin.destroy()
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                TqDesktopChrome {
                    Layout.fillWidth: true
                    targetWindow: subWin
                    title: subWin.panelTitle
                    modeTag: "PANEL"
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    Loader {
                        id: bodyLoader
                        anchors.fill: parent
                        anchors.margins: 14
                        sourceComponent: subWin.contentComp
                        onLoaded: {
                            if (!item) return
                            if (subWin.contentProps) {
                                for (var k in subWin.contentProps) {
                                    if (item.hasOwnProperty(k)) {
                                        item[k] = subWin.contentProps[k]
                                    }
                                }
                            }
                            if (item.hasOwnProperty("panelHost")) item.panelHost = subWin.panelHost
                            if (item.hasOwnProperty("layerHost")) item.layerHost = subLayerStack
                            if (item.hasOwnProperty("toastHost")) item.toastHost = subToastHost
                        }
                    }

                    TqLayerStack {
                        id: subLayerStack
                        anchors.fill: parent
                    }

                    TqToastHost {
                        id: subToastHost
                        anchors.fill: parent
                    }
                }
            }

            TqWindowFrame {
                anchors.fill: parent
                targetWindow: subWin
            }
        }
    }
}
