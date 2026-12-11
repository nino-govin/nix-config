import Quickshell
import Quickshell.Wayland
import QtQuick
import "../state"
import "../theme"
import "../../services"

PanelWindow {
    id: root

    required property var modelData

    screen: modelData
    visible: KeycastService.enabled && SettingsService.keycastShowClicks && !LockState.locked
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "click-ripple"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    mask: Region {}

    function colorFor(button: int): color {
        if (button === 273)
            return Theme.successColor;
        if (button === 274)
            return "#ffffff";
        return Theme.accentColor;
    }

    Connections {
        target: KeycastService
        enabled: root.visible

        function onClicked(x: real, y: real, button: int): void {
            const localX = x - root.modelData.x;
            const localY = y - root.modelData.y;
            if (localX < 0 || localY < 0 || localX > root.width || localY > root.height)
                return;
            ripple.createObject(stage, { x: localX, y: localY, tint: root.colorFor(button) });
        }
    }

    Item {
        id: stage

        anchors.fill: parent
    }

    Component {
        id: ripple

        Item {
            id: wave

            property color tint

            Rectangle {
                id: ring

                anchors.centerIn: parent
                width: 0
                height: width
                radius: width / 2
                color: Theme.withOpacity(wave.tint, 0.18)
                border.width: 3
                border.color: wave.tint
            }

            Rectangle {
                id: dot

                anchors.centerIn: parent
                width: 14
                height: 14
                radius: 7
                color: wave.tint
            }

            ParallelAnimation {
                running: true
                onFinished: wave.destroy()

                NumberAnimation { target: ring; property: "width"; from: 12; to: 72; duration: 480; easing.type: Easing.OutCubic }
                NumberAnimation { target: ring; property: "opacity"; from: 1; to: 0; duration: 480; easing.type: Easing.InQuad }
                NumberAnimation { target: dot; property: "opacity"; from: 0.9; to: 0; duration: 320; easing.type: Easing.OutQuad }
                NumberAnimation { target: dot; property: "scale"; from: 1; to: 0.4; duration: 320; easing.type: Easing.OutQuad }
            }
        }
    }
}
