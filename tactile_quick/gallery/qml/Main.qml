import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import TactileQuick

Window {
    id: root

    width: galleryConfig.initialWidth
    height: galleryConfig.initialHeight
    minimumWidth: galleryConfig.embedded ? 800 : 880
    minimumHeight: galleryConfig.embedded ? 480 : 560
    visible: true
    title: "TactileQuick Gallery"
    color: TqTheme.canvas

    flags: galleryConfig.embedded
           ? (Qt.Window | Qt.FramelessWindowHint)
           : (Qt.Window | Qt.FramelessWindowHint | Qt.WindowSystemMenuHint | Qt.WindowMinimizeButtonHint | Qt.WindowMaximizeButtonHint)

    Component.onCompleted: {
        TqUiProfile.embedded = !!galleryConfig.embedded
        TqUiProfile.softwareRenderer = !!galleryConfig.softwareRenderer
        if (galleryConfig.uiFontFamily) {
            TqTheme.fontFamily = galleryConfig.uiFontFamily
        }
        if (galleryConfig.monoFontFamily) {
            TqTheme.monoFontFamily = galleryConfig.monoFontFamily
        }
    }

    Loader {
        id: shellLoader
        anchors.fill: parent
        sourceComponent: galleryConfig.embedded ? embeddedComp : desktopComp
        onStatusChanged: {
            if (status === Loader.Error) {
                console.error("Failed to load TactileQuickGallery workspace")
                Qt.exit(2)
            }
        }
    }

    Component {
        id: desktopComp
        Item {
            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                TqDesktopChrome {
                    Layout.fillWidth: true
                    targetWindow: root
                    title: "TactileQuick Gallery"
                    modeTag: TqUiProfile.softwareRenderer ? "SW" : "GALLERY"
                }

                GalleryWorkspace {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }

            TqWindowFrame {
                anchors.fill: parent
                targetWindow: root
            }
        }
    }

    Component {
        id: embeddedComp
        GalleryWorkspace {}
    }
}
