pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root

    readonly property bool available: true
    readonly property bool windowsReady: true

    readonly property var workspaces: Hyprland.workspaces.values
        .filter(workspace => workspace.id > 0)
        .sort((a, b) => a.id - b.id)
        .map(workspace => ({
            id: workspace.id,
            idx: workspace.id,
            name: workspace.name,
            output: workspace.monitor ? workspace.monitor.name : "",
            is_active: workspace.active,
            is_focused: workspace.focused,
            is_urgent: workspace.urgent
        }))

    readonly property var windows: Hyprland.toplevels.values
        .filter(toplevel => toplevel.workspace)
        .map(toplevel => ({
            id: toplevel.address,
            workspace_id: toplevel.workspace.id
        }))

    readonly property int refreshRate: {
        const monitor = Hyprland.focusedMonitor;
        return monitor && monitor.lastIpcObject
            ? Math.round(monitor.lastIpcObject.refreshRate || 0) : 0;
    }

    readonly property int activePid: {
        const toplevel = Hyprland.activeToplevel;
        return toplevel && toplevel.lastIpcObject
            ? toplevel.lastIpcObject.pid || 0 : 0;
    }

    function activeWorkspaceFullscreen(outputName: string): bool {
        return Hyprland.workspaces.values.some(workspace => workspace.active
            && workspace.monitor && workspace.monitor.name === outputName
            && workspace.hasFullscreen);
    }

    function focusPid(pid: int): void {
        Hyprland.dispatch("hl.dsp.focus({ window = \"pid:" + pid + "\" })");
    }

    readonly property bool hasOrphanWindows: Hyprland.toplevels.values
        .some(toplevel => !toplevel.workspace)

    onHasOrphanWindowsChanged: if (hasOrphanWindows) refreshDelay.restart()
    Component.onCompleted: refreshDelay.restart()

    Connections {
        target: Hyprland
        function onActiveToplevelChanged(): void { Hyprland.refreshToplevels(); }
    }

    function refreshMonitors(): void {
        Hyprland.refreshMonitors();
    }

    function focusWorkspace(id: int): void {
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })");
    }

    function focusWindow(address: string): void {
        Hyprland.dispatch("hl.dsp.focus({ window = \"address:0x" + address + "\" })");
    }

    function moveWindow(address: string, workspaceId: int): void {
        Hyprland.dispatch("hl.dsp.window.move({ workspace = " + workspaceId
            + ", window = \"address:0x" + address + "\", follow = false })");
        refreshDelay.restart();
    }

    function refreshLayout(): void {
        Hyprland.refreshMonitors();
        Hyprland.refreshWorkspaces();
        Hyprland.refreshToplevels();
    }

    Timer {
        id: refreshDelay

        interval: 120
        onTriggered: Hyprland.refreshToplevels()
    }
}
