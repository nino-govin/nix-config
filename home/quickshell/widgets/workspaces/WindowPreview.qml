import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import "../../components/common"
import "../../components/theme"

Item {
    id: root

    required property var modelData
    required property var overview
    required property int workspaceId
    required property real scaleFactor
    required property point origin

    readonly property var toplevel: modelData
    readonly property var ipc: toplevel.lastIpcObject || ({})
    readonly property bool placed: ipc.at !== undefined && ipc.size !== undefined
    readonly property bool matched: overview.matches(toplevel)
    readonly property bool selected: overview.selectedAddress === toplevel.address
    readonly property bool dragged: overview.dragAddress === toplevel.address

    visible: placed && !ipc.hidden && toplevel.workspace !== null
        && toplevel.workspace.id === workspaceId
    x: placed ? (ipc.at[0] - origin.x) * scaleFactor : 0
    y: placed ? (ipc.at[1] - origin.y) * scaleFactor : 0
    width: placed ? Math.max(24, ipc.size[0] * scaleFactor) : 0
    height: placed ? Math.max(24, ipc.size[1] * scaleFactor) : 0
    z: (ipc.floating ? 1000 : 0) - (ipc.focusHistoryID || 0)
    opacity: dragged ? 0.3 : matched ? 1 : 0.25

    Behavior on opacity {
        MotionAnimation { type: MotionAnimation.FastEffects }
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: ShellMetrics.radiusSmall
        color: Theme.surfaceContainerColor

        ScreencopyView {
            id: capture

            anchors.fill: parent
            captureSource: root.visible && root.overview.shown ? root.toplevel.wayland : null
            live: true
        }

        IconImage {
            anchors.centerIn: parent
            implicitSize: Math.min(48, Math.min(parent.width, parent.height) * 0.5)
            visible: !capture.hasContent
            source: root.overview.iconFor(root.toplevel)
            asynchronous: true
        }

        StateLayer {
            anchors.fill: parent
            hovered: mouse.containsMouse
            pressed: mouse.pressed
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: ShellMetrics.radiusSmall + 2
        color: "transparent"
        border.width: 2
        border.color: Theme.accentColor
        opacity: root.selected || mouse.containsMouse ? 1 : 0

        Behavior on opacity {
            MotionAnimation { type: MotionAnimation.FastEffects }
        }
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        width: 30
        height: 30
        radius: 9
        color: Theme.panelSurfaceColor
        border.color: Theme.surfaceBorderColor
        border.width: 1
        visible: capture.hasContent && root.height > 60

        IconImage {
            anchors.centerIn: parent
            implicitSize: 20
            source: root.overview.iconFor(root.toplevel)
            asynchronous: true
        }
    }

    MouseArea {
        id: mouse

        property point pressPoint

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: root.overview.dragAddress !== "" ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: event => pressPoint = Qt.point(event.x, event.y)
        onPositionChanged: event => {
            if (!pressed)
                return;
            const point = mapToItem(root.overview, event.x, event.y);
            if (root.overview.dragAddress === "") {
                if (Math.hypot(event.x - pressPoint.x, event.y - pressPoint.y) < 6)
                    return;
                root.overview.beginDrag(root.toplevel, root.width, root.height);
            }
            root.overview.moveDrag(point);
        }
        onReleased: event => {
            if (root.overview.dragAddress !== "")
                root.overview.endDrag(mapToItem(root.overview, event.x, event.y));
            else
                root.overview.activate(root.toplevel);
        }
        onEntered: root.overview.selectedAddress = root.toplevel.address
    }
}
