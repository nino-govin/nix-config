import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import "../../components/common"
import "../../components/state"
import "../../components/theme"
import "../../services"

Item {
    id: root

    required property bool shown
    required property var monitor
    required property string screenName

    signal closeRequested

    property string query: ""
    property string selectedAddress: ""
    property string dragAddress: ""
    property var dragToplevel: null
    property int dropWorkspaceId: -1

    readonly property var workspaceIds: {
        const ids = Hyprland.workspaces.values.filter(item => item.id > 0).map(item => item.id);
        return ids.length > 0 ? ids.sort((a, b) => a - b) : [1];
    }

    readonly property int newWorkspaceId: {
        let id = 1;
        while (workspaceIds.includes(id))
            id++;
        return id;
    }

    readonly property var orderedWindows: Hyprland.toplevels.values
        .filter(item => item.workspace && item.workspace.id > 0 && item.lastIpcObject
            && item.lastIpcObject.at !== undefined)
        .sort((a, b) => a.workspace.id - b.workspace.id
            || a.lastIpcObject.at[1] - b.lastIpcObject.at[1]
            || a.lastIpcObject.at[0] - b.lastIpcObject.at[0])

    readonly property var matchedWindows: orderedWindows.filter(item => matches(item))

    readonly property real monitorAspect: monitor && monitor.height > 0 ? monitor.width / monitor.height : 16 / 10
    readonly property int columns: workspaceIds.length <= 3 ? workspaceIds.length
        : Math.ceil(Math.sqrt(workspaceIds.length))
    readonly property int rows: Math.ceil(workspaceIds.length / columns)
    readonly property real gap: ShellMetrics.spaceHuge
    readonly property real headerSpace: 24 + ShellMetrics.spaceSmall
    readonly property real availableWidth: width - 2 * ShellMetrics.spaceHuge * 2
    readonly property real availableHeight: height - search.height - newSlot.height - gap
        - 3 * ShellMetrics.spaceHuge * 1.5
    readonly property real previewWidth: Math.max(80, Math.min(width * 0.46,
        (availableWidth - (columns - 1) * gap) / columns,
        ((availableHeight - (rows - 1) * gap) / rows - headerSpace) * monitorAspect))
    readonly property real previewHeight: previewWidth / monitorAspect

    function windowClass(toplevel: var): string {
        if (toplevel.lastIpcObject && toplevel.lastIpcObject.class)
            return toplevel.lastIpcObject.class;
        return toplevel.wayland ? toplevel.wayland.appId : "";
    }

    function iconFor(toplevel: var): string {
        const appClass = windowClass(toplevel);
        const entry = appClass !== "" ? DesktopEntries.heuristicLookup(appClass) : null;
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : appClass, "application-x-executable");
    }

    function matches(toplevel: var): bool {
        const needle = query.trim().toLowerCase();
        if (needle === "")
            return true;
        return (toplevel.title || "").toLowerCase().includes(needle)
            || windowClass(toplevel).toLowerCase().includes(needle);
    }

    function reset(): void {
        searchInput.text = "";
        dragAddress = "";
        dragToplevel = null;
        dropWorkspaceId = -1;
        const active = Hyprland.activeToplevel;
        selectedAddress = active ? active.address : "";
        searchInput.forceActiveFocus();
    }

    function step(delta: int): void {
        const list = matchedWindows;
        if (list.length === 0)
            return;
        const index = list.findIndex(item => item.address === selectedAddress);
        const next = index < 0 ? 0 : (index + delta + list.length) % list.length;
        selectedAddress = list[next].address;
    }

    function activate(toplevel: var): void {
        closeRequested();
        HyprlandService.focusWindow(toplevel.address);
    }

    function activateSelected(): void {
        const list = matchedWindows;
        const target = list.find(item => item.address === selectedAddress) || list[0];
        if (target)
            activate(target);
    }

    function activateWorkspace(id: int): void {
        closeRequested();
        HyprlandService.focusWorkspace(id);
    }

    function workspaceAt(point: point): int {
        const slot = newSlot.mapFromItem(root, point.x, point.y);
        if (slot.x >= 0 && slot.y >= 0 && slot.x <= newSlot.width && slot.y <= newSlot.height)
            return newWorkspaceId;
        for (let i = 0; i < cards.count; i++) {
            const card = cards.itemAt(i);
            if (card && card.containsOverviewPoint(point))
                return card.workspaceId;
        }
        return -1;
    }

    function beginDrag(toplevel: var, previewW: real, previewH: real): void {
        dragToplevel = toplevel;
        dragAddress = toplevel.address;
        const ratio = Math.min(1, 220 / Math.max(previewW, previewH));
        ghost.width = previewW * ratio;
        ghost.height = previewH * ratio;
    }

    function moveDrag(point: point): void {
        ghost.x = point.x - ghost.width / 2;
        ghost.y = point.y - ghost.height / 2;
        dropWorkspaceId = workspaceAt(point);
    }

    function endDrag(point: point): void {
        const target = workspaceAt(point);
        const toplevel = dragToplevel;
        dragAddress = "";
        dragToplevel = null;
        dropWorkspaceId = -1;
        if (toplevel && toplevel.workspace && target > 0 && target !== toplevel.workspace.id)
            HyprlandService.moveWindow(toplevel.address, target);
    }

    onShownChanged: {
        if (shown)
            reset();
    }

    onQueryChanged: {
        const list = matchedWindows;
        if (!list.some(item => item.address === selectedAddress))
            selectedAddress = list.length > 0 ? list[0].address : "";
    }

    Item {
        anchors.fill: parent
        opacity: root.shown ? 1 : 0

        Behavior on opacity {
            MotionAnimation { type: MotionAnimation.DefaultEffects }
        }

        Image {
            id: wallpaper

            anchors.fill: parent
            source: DisplayedWallpaperState.sourceForScreen(root.screenName)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            source: wallpaper
            autoPaddingEnabled: false
            blurEnabled: true
            blur: 1
            blurMax: 64
            blurMultiplier: 1.4
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.withOpacity("#000000", 0.35)
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    Item {
        id: content

        anchors.fill: parent
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.96

        Behavior on opacity {
            MotionAnimation { type: MotionAnimation.DefaultEffects }
        }

        Behavior on scale {
            MotionAnimation { type: MotionAnimation.DefaultSpatial }
        }

        Rectangle {
            id: search

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: ShellMetrics.spaceHuge * 1.5
            width: Math.min(420, parent.width - 64)
            height: 46
            radius: height / 2
            color: Theme.withOpacity("#ffffff", searchInput.text.length > 0 ? 0.14 : 0.09)

            Text {
                id: searchIcon

                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                text: "󰍉"
                color: Theme.withOpacity("#ffffff", 0.6)
                font.family: Typography.nerdIconFontFamily
                font.pixelSize: 18
            }

            TextInput {
                id: searchInput

                anchors.left: searchIcon.right
                anchors.right: parent.right
                anchors.leftMargin: 10
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                color: "#ffffff"
                selectionColor: Theme.selectedSurfaceColor
                selectedTextColor: Theme.primaryTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 15
                clip: true

                onTextChanged: root.query = text

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        if (text.length > 0)
                            text = "";
                        else
                            root.closeRequested();
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.activateSelected();
                    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                        root.step(1);
                    } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                        root.step(-1);
                    } else {
                        return;
                    }
                    event.accepted = true;
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text.length === 0
                    text: "Search windows..."
                    color: Theme.withOpacity("#ffffff", 0.5)
                    font: searchInput.font
                }
            }
        }

        Item {
            id: stage

            anchors.top: search.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: search.anchors.topMargin + search.height
        }

        Grid {
            id: grid

            anchors.horizontalCenter: parent.horizontalCenter
            y: stage.y + Math.max(ShellMetrics.spaceHuge,
                (stage.height - height - root.gap - newSlot.height) / 2)
            columns: root.columns
            columnSpacing: root.gap
            rowSpacing: root.gap

            Repeater {
                id: cards

                model: root.workspaceIds

                WorkspaceCard {
                    overview: root
                    fallbackMonitor: root.monitor
                    previewWidth: root.previewWidth
                    previewHeight: root.previewHeight
                }
            }
        }

        Rectangle {
            id: newSlot

            readonly property bool dropTarget: root.dragAddress !== ""
                && root.dropWorkspaceId === root.newWorkspaceId

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: grid.bottom
            anchors.topMargin: root.gap
            width: 64
            height: 64
            radius: ShellMetrics.radiusLarge
            color: Theme.withOpacity("#ffffff", dropTarget ? 0.16 : slotMouse.containsMouse ? 0.12 : 0.07)
            border.width: dropTarget ? 2 : 0
            border.color: Theme.accentColor

            Behavior on color {
                MotionColorAnimation { type: MotionAnimation.FastEffects }
            }

            Text {
                anchors.centerIn: parent
                text: "󰐕"
                color: parent.dropTarget ? Theme.accentColor : Theme.primaryTextColor
                font.family: Typography.nerdIconFontFamily
                font.pixelSize: 26
            }

            MouseArea {
                id: slotMouse

                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.activateWorkspace(root.newWorkspaceId)
            }
        }
    }

    ClippingRectangle {
        id: ghost

        visible: root.dragToplevel !== null
        radius: ShellMetrics.radiusSmall
        color: Theme.surfaceContainerColor
        border.color: Theme.accentColor
        border.width: 2
        z: 10

        ScreencopyView {
            id: ghostCapture

            anchors.fill: parent
            captureSource: root.dragToplevel ? root.dragToplevel.wayland : null
            live: true
        }

        IconImage {
            anchors.centerIn: parent
            implicitSize: 40
            visible: !ghostCapture.hasContent
            source: root.dragToplevel ? root.iconFor(root.dragToplevel) : ""
        }
    }
}
