import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import "../../widgets/workspaces"
import "../state"

PanelWindow {
    id: root

    required property var modelData
    readonly property var targetScreen: modelData
    readonly property bool fallbackTarget: OverlayState.workspacesOutputName === ""
        && Quickshell.screens.length > 0
        && targetScreen.name === Quickshell.screens[0].name
    readonly property bool requestedVisible: OverlayState.workspacesVisible
        && (targetScreen.name === OverlayState.workspacesOutputName || fallbackTarget)
    property bool panelVisible: false

    onRequestedVisibleChanged: {
        if (requestedVisible) {
            closeDelay.stop();
            panelVisible = true;
        } else if (panelVisible) {
            closeDelay.restart();
        }
    }

    screen: targetScreen
    visible: panelVisible
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "workspace-overview"
    WlrLayershell.keyboardFocus: requestedVisible
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        right: true
        bottom: true
        left: true
    }

    WorkspaceOverview {
        anchors.fill: parent
        shown: root.requestedVisible
        monitor: Hyprland.monitorFor(root.targetScreen)
        screenName: root.targetScreen.name
        onCloseRequested: OverlayState.hideWorkspaces()
    }

    Timer {
        id: closeDelay

        interval: 220
        onTriggered: root.panelVisible = false
    }
}
