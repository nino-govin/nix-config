import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import "../../components/common"
import "../../components/state"
import "../../components/theme"

Item {
    id: root

    required property int modelData
    required property var overview
    required property var fallbackMonitor
    required property real previewWidth
    required property real previewHeight

    readonly property int workspaceId: modelData
    readonly property var workspace: Hyprland.workspaces.values.find(item => item.id === workspaceId) || null
    readonly property var monitor: workspace && workspace.monitor ? workspace.monitor : fallbackMonitor
    readonly property real monitorWidth: monitor ? monitor.width / monitor.scale : 1
    readonly property point origin: monitor ? Qt.point(monitor.x, monitor.y) : Qt.point(0, 0)
    readonly property bool focused: workspace !== null && workspace.focused
    readonly property bool dropTarget: overview.dragAddress !== ""
        && overview.dropWorkspaceId === workspaceId

    width: previewWidth
    height: previewHeight + ShellMetrics.spaceSmall + label.height

    function containsOverviewPoint(point: point): bool {
        const local = mapFromItem(overview, point.x, point.y);
        return local.x >= 0 && local.y >= 0 && local.x <= width && local.y <= height;
    }

    Rectangle {
        anchors.fill: screen
        anchors.margins: -4
        radius: screen.radius + 4
        color: "transparent"
        border.width: 2
        border.color: Theme.accentColor
        opacity: root.dropTarget ? 1 : root.focused ? 0.75 : 0

        Behavior on opacity {
            MotionAnimation { type: MotionAnimation.FastEffects }
        }
    }

    RectangularShadow {
        anchors.fill: screen
        radius: screen.radius
        blur: 24
        spread: 0
        offset.y: 6
        color: Theme.withOpacity("#000000", 0.45)
    }

    ClippingRectangle {
        id: screen

        width: root.previewWidth
        height: root.previewHeight
        radius: ShellMetrics.radiusLarge
        color: Theme.wallpaperFallbackColor

        Image {
            anchors.fill: parent
            source: DisplayedWallpaperState.sourceForScreen(root.overview.screenName)
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: root.previewWidth * 2
            asynchronous: true
            smooth: true
        }

        StateLayer {
            anchors.fill: parent
            stateColor: "#ffffff"
            hovered: background.containsMouse
            pressed: background.pressed
        }

        MouseArea {
            id: background

            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.overview.activateWorkspace(root.workspaceId)
        }

        Item {
            anchors.fill: parent

            Repeater {
                model: Hyprland.toplevels

                WindowPreview {
                    overview: root.overview
                    workspaceId: root.workspaceId
                    scaleFactor: root.previewWidth / root.monitorWidth
                    origin: root.origin
                }
            }
        }
    }

    Text {
        id: label

        anchors.horizontalCenter: screen.horizontalCenter
        anchors.top: screen.bottom
        anchors.topMargin: ShellMetrics.spaceSmall
        text: root.workspaceId
        color: root.focused ? Theme.accentColor : Theme.withOpacity("#ffffff", 0.55)
        font.family: Typography.bodyFontFamily
        font.pixelSize: Typography.titleMedium
        font.weight: root.focused ? Font.DemiBold : Font.Normal
    }
}
