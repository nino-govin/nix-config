pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root

    property bool active: false
    property var entries: ({})
    property var nodeKeys: ({})
    property var pendingTarget: null
    property string selectedKey: ""
    readonly property string actualKey: Pipewire.defaultAudioSink
        ? nodeKeys[Pipewire.defaultAudioSink.id] || "" : ""
    readonly property string currentKey: selectedKey || actualKey
    readonly property var currentEntry: entries[currentKey] || null
    readonly property string currentLabel: currentEntry ? currentEntry.label
        : Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.description : "No output"
    readonly property string currentKind: currentEntry ? currentEntry.kind : "speaker"
    readonly property var kindOrder: ["speaker", "headphones", "display", "bluetooth"]
    readonly property var sinkIds: Pipewire.nodes.values
        .filter(node => node.audio && node.isSink && !node.isStream)
        .map(node => node.id)
        .join(",")

    readonly property ListModel outputs: ListModel {}

    onActualKeyChanged: {
        if (actualKey === selectedKey)
            selectedKey = "";
    }

    function setOutput(key) {
        const entry = entries[key];
        if (!entry || key === currentKey)
            return;
        selectedKey = key;
        selectionTimeout.restart();
        if (entry.nodeId >= 0) {
            const node = Pipewire.nodes.values.find(candidate => candidate.id === entry.nodeId);
            if (node)
                Pipewire.preferredDefaultAudioSink = node;
            return;
        }
        pendingTarget = entry.target;
        profileSetter.command = ["wpctl", "set-profile", String(entry.target.device),
            String(entry.target.profile)];
        profileSetter.running = true;
    }

    function refresh() {
        debounce.restart();
    }

    function kindOf(portType, api, iconName) {
        if (api === "bluez5")
            return "bluetooth";
        if (portType === "hdmi" || iconName === "video-display")
            return "display";
        if (portType === "headphones" || portType === "headset")
            return "headphones";
        return "speaker";
    }

    function routeInfo(route) {
        const extra = {};
        const pairs = route.info || [];
        for (let i = 1; i + 1 < pairs.length; i += 2)
            extra[pairs[i]] = pairs[i + 1];
        return extra;
    }

    function collectRoutes(objects) {
        const routes = {};
        const inactive = [];
        for (const object of objects) {
            const params = object.info && object.info.params;
            if (!params || !params.EnumRoute)
                continue;
            const profile = (params.Profile || [])[0];
            const activeRoutes = {};
            for (const route of params.Route || [])
                activeRoutes[route.device] = route.index;
            for (const route of params.EnumRoute) {
                if (route.direction !== "Output" || route.available === "no")
                    continue;
                const extra = routeInfo(route);
                const entry = {
                    key: object.id + ":" + route.name,
                    label: route.description,
                    kind: kindOf(extra["port.type"] || "", "", extra["device.icon_name"] || "")
                };
                const profiles = route.profiles || [];
                if (profile && profiles.includes(profile.index)) {
                    for (const device of route.devices || []) {
                        const slot = object.id + ":" + device;
                        if (!routes[slot] || activeRoutes[device] === route.index)
                            routes[slot] = entry;
                    }
                } else if (profile && profile.index !== 0 && profiles.length > 0) {
                    entry.target = {
                        device: object.id,
                        profile: profiles[0],
                        routeDevice: (route.devices || [])[0]
                    };
                    inactive.push(entry);
                }
            }
        }
        return { routes: routes, inactive: inactive };
    }

    function parse(text) {
        let objects;
        try {
            objects = JSON.parse(text);
        } catch (error) {
            return;
        }

        const collected = collectRoutes(objects);
        const nextEntries = {};
        const nextNodeKeys = {};
        let pendingNode = null;

        for (const object of objects) {
            const props = object.info && object.info.props;
            if (!props || props["media.class"] !== "Audio/Sink")
                continue;
            const hasRoute = props["card.profile.device"] !== undefined;
            const route = collected.routes[props["device.id"] + ":" + props["card.profile.device"]];
            if (hasRoute && !route && props["device.api"] !== "bluez5")
                continue;
            const entry = route ? Object.assign({}, route) : {
                key: props["node.name"],
                label: String(props["node.description"] || props["node.nick"] || props["node.name"]),
                kind: kindOf("", props["device.api"], props["device.icon-name"] || "")
            };
            entry.nodeId = object.id;
            nextEntries[entry.key] = entry;
            nextNodeKeys[object.id] = entry.key;
            if (pendingTarget && props["device.id"] === pendingTarget.device
                && props["card.profile.device"] === pendingTarget.routeDevice)
                pendingNode = object.id;
        }

        for (const entry of collected.inactive) {
            if (nextEntries[entry.key])
                continue;
            entry.nodeId = -1;
            nextEntries[entry.key] = entry;
        }

        entries = nextEntries;
        nodeKeys = nextNodeKeys;
        sync();

        if (pendingNode !== null) {
            const node = Pipewire.nodes.values.find(candidate => candidate.id === pendingNode);
            if (node) {
                Pipewire.preferredDefaultAudioSink = node;
                pendingTarget = null;
            }
        }
    }

    function sync() {
        const ordered = Object.values(entries).sort((a, b) =>
            kindOrder.indexOf(a.kind) - kindOrder.indexOf(b.kind) || a.label.localeCompare(b.label));
        for (let i = outputs.count - 1; i >= 0; i--) {
            if (!entries[outputs.get(i).key])
                outputs.remove(i);
        }
        ordered.forEach((entry, index) => {
            let found = -1;
            for (let i = 0; i < outputs.count; i++) {
                if (outputs.get(i).key === entry.key) {
                    found = i;
                    break;
                }
            }
            const row = { key: entry.key, label: entry.label, kind: entry.kind };
            if (found < 0) {
                outputs.insert(index, row);
                return;
            }
            if (found !== index)
                outputs.move(found, index, 1);
            if (outputs.get(index).label !== entry.label)
                outputs.setProperty(index, "label", entry.label);
            if (outputs.get(index).kind !== entry.kind)
                outputs.setProperty(index, "kind", entry.kind);
        });
    }

    Component.onCompleted: refresh()
    onActiveChanged: {
        if (active)
            refresh();
    }
    onSinkIdsChanged: refresh()

    Process {
        id: dumper

        command: ["pw-dump"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Process {
        id: profileSetter

        onExited: root.refresh()
    }

    Timer {
        id: selectionTimeout

        interval: 4000
        onTriggered: root.selectedKey = ""
    }

    Timer {
        interval: 3000
        running: root.active
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        id: debounce

        interval: 150
        onTriggered: {
            if (dumper.running)
                restart();
            else
                dumper.running = true;
        }
    }
}
