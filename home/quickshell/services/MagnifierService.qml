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
        + " locked=" + locked
        + " centered=" + centered
        + " hideCursor=" + SettingsService.magnifierHideCursor
        + " zoom=" + SettingsService.magnifierZoom
        + " radius=" + SettingsService.magnifierRadius
        + " fisheye=" + SettingsService.magnifierFisheye
        + " aberration=" + SettingsService.magnifierAberration
        + " grid=" + SettingsService.magnifierPixelGrid
        + " picker=" + SettingsService.magnifierPicker
        + " coords=" + SettingsService.magnifierCoordinates
        + " ruler=" + SettingsService.magnifierRuler
        + " hideOnShare=" + SettingsService.magnifierHideInScreenshots
        + " optics=" + !economy
        + " animate=" + (!economy && !SettingsService.reduceMotion)
        + " smooth=" + !SettingsService.reduceMotion
        + " rim=" + [rimColor.r, rimColor.g, rimColor.b, rimColor.a].map(value => value.toFixed(3)).join(",")
    property string sentCommand: ""
    property var actions: []

    function send(action: string): void {
        actions = actions.concat([action]);
        push();
    }

    function show(): void {
        if (!shown)
            send("magnifier toggle");
    }

    function hide(): void {
        if (shown)
            send("magnifier toggle");
    }

    function toggle(): void { send("magnifier toggle"); }
    function togglePin(): void { send("magnifier togglePin"); }
    function togglePlacement(): void { send("magnifier togglePlacement"); }
    function toggleCursor(): void { send("magnifier toggleCursor"); }

    function scaleSetting(key: string, factor: real): void {
        SettingsService.setValue(key, SettingsService[key] * factor);
    }

    function push(): void {
        if (!socket.connected && (actions.length > 0 || sentCommand !== command))
            socket.connected = true;
    }

    onCommandChanged: push()
    Component.onCompleted: push()

    Socket {
        id: socket
        path: root.runtimeDir + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/.socket.sock"
        onConnectedChanged: {
            if (connected) {
                let request = root.command;
                if (root.actions.length > 0) {
                    request = root.actions[0];
                    root.actions = root.actions.slice(1);
                } else {
                    root.sentCommand = request;
                }
                write(request);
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
            if (values.length !== 6 || !values.every(Number.isFinite))
                return;
            SettingsService.setValue("magnifierZoom", values[0]);
            SettingsService.setValue("magnifierRadius", values[1]);
            root.shown = values[2] === 1;
            root.pinned = values[3] === 1;
            SettingsService.setValue("magnifierPlacement", values[4] === 1 ? "centered" : "beside");
            SettingsService.setValue("magnifierHideCursor", values[5] === 1);
        }
    }

    IpcHandler {
        target: "magnifier"

        function toggle(): void { root.toggle(); }
        function open(): void { root.show(); }
        function close(): void { root.hide(); }
        function togglePin(): void { root.togglePin(); }
        function togglePlacement(): void { root.togglePlacement(); }
        function toggleCursor(): void { root.toggleCursor(); }
        function zoomIn(): void { root.scaleSetting("magnifierZoom", 1.25); }
        function zoomOut(): void { root.scaleSetting("magnifierZoom", 1 / 1.25); }
        function grow(): void { root.scaleSetting("magnifierRadius", 1.15); }
        function shrink(): void { root.scaleSetting("magnifierRadius", 1 / 1.15); }
        function getVisible(): bool { return root.shown && !root.locked; }
    }
}
