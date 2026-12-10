pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property bool shown: false
    property bool pinned: false
    property bool locked: false
    property color rimColor: "#e689b4fa"

    readonly property bool economy: PowerProfileService.mode === "economy"
    readonly property bool centered: SettingsService.magnifierPlacement === "centered"
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR")
    readonly property string command: "magnifier set"
        + " active=" + (shown && !locked)
        + " pinned=" + pinned
        + " centered=" + centered
        + " zoom=" + SettingsService.magnifierZoom
        + " radius=" + SettingsService.magnifierRadius
        + " fisheye=" + SettingsService.magnifierFisheye
        + " aberration=" + SettingsService.magnifierAberration
        + " grid=" + SettingsService.magnifierPixelGrid
        + " hideOnShare=" + SettingsService.magnifierHideInScreenshots
        + " optics=" + !economy
        + " animate=" + (!economy && !SettingsService.reduceMotion)
        + " smooth=" + !SettingsService.reduceMotion
        + " rim=" + [rimColor.r, rimColor.g, rimColor.b, rimColor.a].map(value => value.toFixed(3)).join(",")
    property string sentCommand: ""

    function show(): void { shown = true; }
    function hide(): void { shown = false; pinned = false; }
    function toggle(): void { shown ? hide() : show(); }

    function togglePin(): void {
        if (shown)
            pinned = !pinned;
    }

    function togglePlacement(): void {
        SettingsService.setValue("magnifierPlacement", centered ? "beside" : "centered");
    }

    function scaleSetting(key: string, factor: real): void {
        SettingsService.setValue(key, SettingsService[key] * factor);
    }

    function push(): void {
        if (!socket.connected && sentCommand !== command)
            socket.connected = true;
    }

    onCommandChanged: push()
    Component.onCompleted: push()

    Socket {
        id: socket
        path: root.runtimeDir + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/.socket.sock"
        onConnectedChanged: {
            if (connected) {
                root.sentCommand = root.command;
                write(root.sentCommand);
                flush();
            } else {
                root.push();
            }
        }
        parser: SplitParser {
            splitMarker: ""
            onRead: socket.connected = false
        }
    }

    FileView {
        path: root.runtimeDir + "/hypr-magnifier-state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const values = text().trim().split(" ").map(Number);
            if (values.length === 2 && values.every(Number.isFinite)) {
                SettingsService.setValue("magnifierZoom", values[0]);
                SettingsService.setValue("magnifierRadius", values[1]);
            }
        }
    }

    IpcHandler {
        target: "magnifier"

        function toggle(): void { root.toggle(); }
        function open(): void { root.show(); }
        function close(): void { root.hide(); }
        function togglePin(): void { root.togglePin(); }
        function togglePlacement(): void { root.togglePlacement(); }
        function zoomIn(): void { root.scaleSetting("magnifierZoom", 1.25); }
        function zoomOut(): void { root.scaleSetting("magnifierZoom", 1 / 1.25); }
        function grow(): void { root.scaleSetting("magnifierRadius", 1.15); }
        function shrink(): void { root.scaleSetting("magnifierRadius", 1 / 1.15); }
        function getVisible(): bool { return root.shown && !root.locked; }
    }
}
