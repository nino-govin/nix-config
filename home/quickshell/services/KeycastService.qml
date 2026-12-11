pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    signal clicked(real x, real y, int button)

    property bool enabled: false
    property bool available: false
    property int nextUid: 0
    readonly property int maxEntries: 5
    readonly property int lifetimeMs: 2200
    readonly property ListModel entries: ListModel {}
    readonly property var names: ({
        Return: "Enter",
        KP_Enter: "Enter",
        BackSpace: "⌫",
        Escape: "Esc",
        Tab: "Tab",
        ISO_Left_Tab: "Tab",
        Delete: "Del",
        Insert: "Ins",
        Left: "←",
        Right: "→",
        Up: "↑",
        Down: "↓",
        Page_Up: "PgUp",
        Page_Down: "PgDn",
        Home: "Home",
        End: "End",
        Print: "PrtSc",
        space: "Space",
        Menu: "Menu"
    })

    function toggle(): void {
        apply(!enabled);
    }

    function apply(value: bool): void {
        commander.command = ["hyprctl", "keycast", "set", "enabled=" + (value ? 1 : 0),
            "all=" + (SettingsService.keycastAllKeys ? 1 : 0)];
        commander.running = true;
    }

    function label(name: string, text: string): string {
        if (names[name])
            return names[name];
        if (name.startsWith("XF86"))
            return name.slice(4).replace(/([a-z])([A-Z])/g, "$1 $2");
        if (text.length === 1)
            return text.toUpperCase();
        return name;
    }

    function push(data: string): void {
        const parts = data.split("|");
        if (parts.length < 2)
            return;
        const keys = parts[0] ? parts[0].split("+") : [];
        keys.push(label(parts[1], parts.slice(2).join("|")));
        const combo = keys.join("\u0001");
        const now = Date.now();

        const last = entries.count > 0 ? entries.get(entries.count - 1) : null;
        if (last && last.combo === combo && now - last.updated < 1000) {
            entries.setProperty(entries.count - 1, "repeat", last.repeat + 1);
            entries.setProperty(entries.count - 1, "updated", now);
            return;
        }

        nextUid++;
        entries.append({ uid: nextUid, combo: combo, repeat: 1, updated: now });
        while (entries.count > maxEntries)
            entries.remove(0);
        pruner.restart();
    }

    function prune(): void {
        const now = Date.now();
        while (entries.count > 0 && now - entries.get(0).updated >= lifetimeMs)
            entries.remove(0);
        if (entries.count > 0)
            pruner.restart();
    }

    Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "keycast") {
                root.push(event.data);
            } else if (event.name === "keycastclick") {
                const parts = event.data.split(",").map(Number);
                if (SettingsService.keycastShowClicks && parts.length === 3)
                    root.clicked(parts[0], parts[1], parts[2]);
            } else if (event.name === "keycaststate") {
                const parts = event.data.split(",");
                root.enabled = parts[0] === "1";
                if (!root.enabled)
                    root.entries.clear();
            }
        }
    }

    Connections {
        target: SettingsService

        function onKeycastAllKeysChanged(): void {
            if (root.enabled)
                root.apply(true);
        }
    }

    Process {
        id: commander
    }

    Process {
        id: reader

        running: true
        command: ["hyprctl", "keycast", "state"]
        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.trim().match(/^([01]) ([01])$/);
                root.available = match !== null;
                root.enabled = match !== null && match[1] === "1";
            }
        }
    }

    Timer {
        id: pruner

        interval: 250
        onTriggered: root.prune()
    }
}
