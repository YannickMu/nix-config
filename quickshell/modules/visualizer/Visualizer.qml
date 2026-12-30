import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.modules.singletons

// Audio bars along the bottom of the screen while music plays. Lives on the
// bottom layer: above the awww wallpaper, below all windows, click-through.
PanelWindow {
    id: root
    property var modelData
    screen: modelData

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell:visualizer"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        left: true
        right: true
        bottom: true
    }
    implicitHeight: Math.round(root.modelData.height * 0.35)
    color: "transparent"
    mask: Region {}
    visible: Music.playing || bars.opacity > 0

    Row {
        id: bars
        anchors {
            fill: parent
            leftMargin: 16
            rightMargin: 16
        }
        spacing: 6
        opacity: Music.playing ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 600
                easing.type: Easing.OutCubic
            }
        }

        Repeater {
            model: Cava.barCount

            Rectangle {
                required property int index
                width: (bars.width - bars.spacing * (Cava.barCount - 1)) / Cava.barCount
                height: Math.max(width, bars.height * (Cava.values[index] ?? 0))
                y: bars.height - height
                topLeftRadius: width / 2
                topRightRadius: width / 2
                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: "#ccffffff"
                    }
                    GradientStop {
                        position: 1.0
                        color: "#14ffffff"
                    }
                }

                Behavior on height {
                    NumberAnimation {
                        duration: 80
                    }
                }
            }
        }
    }
}
