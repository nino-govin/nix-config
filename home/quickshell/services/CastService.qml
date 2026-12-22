pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root

    readonly property string daemonUnit: "gnome-network-displays-daemon.service"
    readonly property string virtualOutput: "CAST"
    readonly property var managerCall: ["busctl", "--user", "org.gnome.NetworkDisplays.Daemon",
        "/org/gnome/NetworkDisplays/Manager", "org.gnome.NetworkDisplays.Manager"]

    property bool discoveryRequested: false
    property var displays: []
    property string streamUnit: ""
    property string streamUuid: ""
    property string streamName: ""
    property bool streamExtended: false
    property bool starting: false
    property string lastError: ""

    readonly property bool casting: streamUnit !== "" || starting
    readonly property bool discovering: discoveryRequested && !casting
    readonly property bool daemonWanted: starting || discovering
    readonly property var tvSink: casting
        ? Pipewire.nodes.values.find(node => node.isSink && !node.isStream
            && node.name.startsWith("gnome_network_displays_")) || null
        : null

    onTvSinkChanged: {
        if (tvSink)
            Pipewire.preferredDefaultAudioSink = tvSink;
    }

    onDaemonWantedChanged: {
        daemonControl.command = ["systemctl", "--user", daemonWanted ? "start" : "stop", daemonUnit];
        daemonControl.running = true;
    }

    onDiscoveringChanged: {
        if (!discovering)
            displays = [];
    }

    function mirrorOutput(): string {
        if (Hyprland.focusedMonitor && Hyprland.focusedMonitor.name !== virtualOutput)
            return Hyprland.focusedMonitor.name;
        const monitor = Hyprland.monitors.values.find(item => item.name !== virtualOutput);
        return monitor ? monitor.name : "";
    }

    function cast(uuid: string, name: string): void {
        if (casting)
            return;
        const extend = SettingsService.castMode === "extend";
        const output = extend ? virtualOutput : mirrorOutput();
        lastError = "";
        streamUuid = uuid;
        streamName = name;
        streamExtended = extend;
        starting = true;
        starter.command = ["sh", "-c", starter.script, "sh", uuid, output, extend ? "1" : "0", virtualOutput];
        starter.running = true;
    }

    function stop(): void {
        if (!casting)
            return;
        stopper.command = ["sh", "-c", stopper.script, "sh", streamUnit, streamExtended ? "1" : "0", virtualOutput];
        stopper.running = true;
        streamUnit = "";
        streamUuid = "";
        streamName = "";
        starting = false;
    }

    function fail(message: string): void {
        stop();
        lastError = message;
    }

    function toggle(uuid: string, name: string): void {
        if (casting && streamUuid === uuid)
            stop();
        else
            cast(uuid, name);
    }

    function setDisplays(next): void {
        if (JSON.stringify(next) !== JSON.stringify(displays))
            displays = next;
    }

    function parseDisplays(text: string): void {
        try {
            setDisplays(JSON.parse(text).data.map(item => ({
                uuid: item.uuid.data,
                name: item["display-name"].data
            })).sort((a, b) => a.name.localeCompare(b.name)));
        } catch (error) {
            setDisplays([]);
        }
    }

    Process {
        id: daemonControl
    }

    Process {
        id: displayPoller
        command: root.managerCall.slice(0, 2).concat(["-j", "get-property"],
            root.managerCall.slice(2), ["Displays"])
        stdout: StdioCollector {
            onStreamFinished: root.parseDisplays(text)
        }
    }

    Timer {
        interval: 2000
        running: root.discovering
        repeat: true
        onTriggered: if (!displayPoller.running) displayPoller.running = true
    }

    Process {
        id: starter

        readonly property string script: `
            if [ "$3" = 1 ]; then
                hyprctl output create headless "$4" >/dev/null
                hyprctl eval "hl.monitor({ output = \\"$4\\", mode = \\"1920x1080@60\\", position = \\"auto-left\\", scale = 1 })" >/dev/null
            fi
            printf %s "$2" > "/run/user/$(id -u)/cast-target"
            busctl --user call org.gnome.NetworkDisplays.Daemon /org/gnome/NetworkDisplays/Manager \\
                org.gnome.NetworkDisplays.Manager StartStream s "$1" | cut -d '"' -f 2
        `

        stdout: StdioCollector {
            onStreamFinished: {
                const unit = text.trim();
                if (unit.endsWith(".service")) {
                    root.streamUnit = unit;
                    root.starting = false;
                } else if (root.starting) {
                    root.fail("Could not start the stream");
                }
            }
        }
        onExited: code => {
            if (code !== 0 && root.starting)
                root.fail("Could not start the stream");
        }
    }

    Process {
        id: stopper

        readonly property string script: `
            [ -n "$1" ] && systemctl --user stop "$1"
            [ -n "$1" ] && systemctl --user reset-failed "$1" 2>/dev/null
            rm -f "/run/user/$(id -u)/cast-target"
            [ "$2" = 1 ] && hyprctl output remove "$3" >/dev/null
            true
        `
    }

    Process {
        id: unitWatcher
        command: ["systemctl", "--user", "is-active", root.streamUnit]
        stdout: StdioCollector {
            onStreamFinished: {
                const state = text.trim();
                if (root.streamUnit !== "" && !["active", "activating", "reloading"].includes(state)) {
                    if (state === "failed")
                        root.lastError = "Stream ended unexpectedly";
                    root.stop();
                }
            }
        }
    }

    Timer {
        interval: 2000
        running: root.streamUnit !== ""
        repeat: true
        onTriggered: if (!unitWatcher.running) unitWatcher.running = true
    }

    Process {
        id: recovery

        running: true
        command: ["sh", "-c", `
            unit=$(systemctl --user list-units --plain --no-legend --state=active,activating \
                "gnome-network-displays-stream-*" | cut -d " " -f 1 | head -n 1)
            extended=0
            hyprctl monitors | grep -q "^Monitor $1 " && extended=1
            if [ -z "$unit" ]; then
                rm -f "/run/user/$(id -u)/cast-target"
                [ "$extended" = 1 ] && hyprctl output remove "$1" >/dev/null
                exit 0
            fi
            echo "$unit $extended"
        `, "sh", root.virtualOutput]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(" ");
                if (parts.length !== 2 || !parts[0].endsWith(".service"))
                    return;
                root.streamUnit = parts[0];
                root.streamExtended = parts[1] === "1";
                root.streamName = "TV";
            }
        }
    }

    IpcHandler {
        target: "cast"

        function stop(): void { root.stop(); }
        function getCasting(): bool { return root.casting; }
    }
}
