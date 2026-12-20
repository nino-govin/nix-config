pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../../services"

Singleton {
    id: root

    readonly property string controlCenter: "controlCenter"
    readonly property string utilityCenter: "utilityCenter"
    readonly property string launcher: "launcher"
    readonly property string wallpaperPicker: "wallpaperPicker"
    readonly property string powerMenu: "powerMenu"
    readonly property string settings: "settings"
    readonly property string energy: "energy"
    readonly property string memory: "memory"
    readonly property string dev: "dev"
    readonly property string keybinds: "keybinds"
    readonly property string workspaces: "workspaces"

    property string activeOverlay: ""
    property string utilityPage: "notifications"
    property string launcherInitialQuery: ""
    property int launcherRequestSerial: 0
    property string wallpaperOutputName: ""
    property int wallpaperRequestSerial: 0
    property string settingsOutputName: ""
    property int settingsRequestSerial: 0
    property bool statusBarHovered: false
    property bool statusBarHidden: false
    property string osdKind: "volume"
    property bool osdVisible: false
    property string pendingLockOsd: ""
    property string screenshotPath: ""
    property bool screenshotVisible: false
    property bool screenshotHovered: false
    property bool idleWarningVisible: false
    property bool polkitVisible: false
    property int idleWarningSeconds: 10
    property int idleWarningSerial: 0

    readonly property bool controlCenterVisible: activeOverlay === controlCenter
    readonly property bool utilityCenterVisible: activeOverlay === utilityCenter
    readonly property bool launcherVisible: activeOverlay === launcher
    readonly property bool wallpaperPickerVisible: activeOverlay === wallpaperPicker
    readonly property bool powerMenuVisible: activeOverlay === powerMenu
    readonly property bool settingsVisible: activeOverlay === settings
    readonly property bool energyVisible: activeOverlay === energy
    readonly property bool memoryVisible: activeOverlay === memory
    readonly property bool devVisible: activeOverlay === dev
    readonly property bool keybindsVisible: activeOverlay === keybinds
    readonly property bool workspacesVisible: activeOverlay === workspaces
    property string workspacesOutputName: ""

    function toggle(overlay: string): void {
        activeOverlay = activeOverlay === overlay ? "" : overlay;
    }

    function show(overlay: string): void {
        activeOverlay = overlay;
    }

    function hide(overlay: string): void {
        if (activeOverlay === overlay)
            activeOverlay = "";
    }

    function toggleControlCenter(): void {
        toggle(controlCenter);
    }

    function hideControlCenter(): void {
        hide(controlCenter);
    }

    function toggleUtilityCenter(): void {
        toggle(utilityCenter);
    }

    function hideUtilityCenter(): void {
        hide(utilityCenter);
    }

    function toggleLauncher(): void {
        if (launcherVisible) {
            hideLauncher();
        } else {
            showLauncher();
        }
    }

    function showLauncher(): void {
        launcherInitialQuery = "";
        launcherRequestSerial++;
        show(launcher);
    }

    function showClipboardLauncher(): void {
        launcherInitialQuery = "/clip ";
        launcherRequestSerial++;
        show(launcher);
    }

    function showScreenshot(path: string): void {
        screenshotPath = path;
        screenshotVisible = true;
        screenshotTimer.restart();
    }

    function hideScreenshot(): void {
        screenshotVisible = false;
    }

    function showOsd(kind: string): void {
        osdKind = kind;
        osdVisible = true;
        osdTimer.restart();
    }

    function hideLauncher(): void {
        hide(launcher);
    }

    function focusedOutputName(): string {
        const workspace = HyprlandService.workspaces.find(item => item.is_focused);
        return workspace && workspace.output ? workspace.output : "";
    }

    function showWallpaperPicker(): void {
        wallpaperOutputName = focusedOutputName();
        wallpaperRequestSerial++;
        show(wallpaperPicker);
    }

    function hideWallpaperPicker(): void {
        hide(wallpaperPicker);
    }

    function showSettings(): void {
        settingsOutputName = focusedOutputName();
        settingsRequestSerial++;
        show(settings);
    }

    function hideSettings(): void {
        hide(settings);
    }

    function togglePowerMenu(): void {
        toggle(powerMenu);
    }

    function hidePowerMenu(): void {
        hide(powerMenu);
    }

    function toggleEnergy(): void {
        toggle(energy);
    }

    function hideEnergy(): void {
        hide(energy);
    }

    function toggleMemory(): void {
        toggle(memory);
    }

    function hideMemory(): void {
        hide(memory);
    }

    function toggleDev(): void {
        toggle(dev);
    }

    function hideDev(): void {
        hide(dev);
    }

    function toggleKeybinds(): void {
        if (!keybindsVisible)
            KeybindService.reload();
        toggle(keybinds);
    }

    function hideKeybinds(): void {
        hide(keybinds);
    }

    function toggleWorkspaces(): void {
        if (workspacesVisible) {
            hide(workspaces);
            return;
        }
        workspacesOutputName = focusedOutputName();
        HyprlandService.refreshLayout();
        show(workspaces);
    }

    function hideWorkspaces(): void {
        hide(workspaces);
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggleLauncher();
        }

        function show(): void {
            root.showLauncher();
        }

        function showClipboard(): void {
            root.showClipboardLauncher();
        }

        function hide(): void {
            root.hideLauncher();
        }

        function setVisible(visible: bool): void {
            if (visible)
                root.showLauncher();
            else
                root.hideLauncher();
        }

        function getVisible(): bool {
            return root.launcherVisible;
        }
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            if (root.wallpaperPickerVisible)
                root.hideWallpaperPicker();
            else
                root.showWallpaperPicker();
        }

        function show(): void {
            root.showWallpaperPicker();
        }

        function hide(): void {
            root.hideWallpaperPicker();
        }

        function setVisible(visible: bool): void {
            if (visible)
                root.showWallpaperPicker();
            else
                root.hideWallpaperPicker();
        }

        function getVisible(): bool {
            return root.wallpaperPickerVisible;
        }
    }

    Timer {
        id: osdTimer
        interval: 1500
        onTriggered: root.osdVisible = false
    }

    IpcHandler {
        target: "audio"

        function raise(): void {
            if (AudioService.muted)
                AudioService.toggleMuted();
            AudioService.setVolume(AudioService.volume + 0.05);
            root.showOsd("volume");
        }

        function lower(): void {
            AudioService.setVolume(AudioService.volume - 0.05);
            root.showOsd("volume");
        }

        function toggleMute(): void {
            AudioService.toggleMuted();
            root.showOsd("volume");
        }

        function toggleMicMute(): void {
            AudioService.toggleMicrophoneMuted();
            root.showOsd("microphone");
        }
    }

    IpcHandler {
        target: "keyboard"

        function lock(kind: string): void {
            root.pendingLockOsd = kind === "num" ? "numLock" : "capsLock";
            KeyboardLayoutService.refreshLocks();
        }
    }

    Connections {
        target: KeyboardLayoutService

        function onLocksRead(): void {
            if (root.pendingLockOsd === "")
                return;
            root.showOsd(root.pendingLockOsd);
            root.pendingLockOsd = "";
        }
    }

    IpcHandler {
        target: "brightness"

        function raise(): void {
            BrightnessService.setBrightness(BrightnessService.brightness + 0.05);
            root.showOsd("brightness");
        }

        function lower(): void {
            BrightnessService.setBrightness(BrightnessService.brightness - 0.05);
            root.showOsd("brightness");
        }
    }

    IpcHandler {
        target: "idle"

        function warn(seconds: int): void {
            root.idleWarningSeconds = Math.max(1, seconds);
            root.idleWarningSerial++;
            root.idleWarningVisible = true;
        }

        function cancel(): void {
            root.idleWarningVisible = false;
        }
    }

    IpcHandler {
        target: "notifications"

        function toggleDoNotDisturb(): void {
            NotificationService.toggleDoNotDisturb();
        }
    }

    IpcHandler {
        target: "powermenu"

        function toggle(): void {
            root.togglePowerMenu();
        }

        function hide(): void {
            root.hidePowerMenu();
        }
    }

    IpcHandler {
        target: "energy"

        function toggle(): void {
            root.toggleEnergy();
        }

        function hide(): void {
            root.hideEnergy();
        }

        function setProfile(mode: string): void {
            PowerProfileService.setMode(mode);
        }
    }

    IpcHandler {
        target: "memory"

        function toggle(): void {
            root.toggleMemory();
        }

        function hide(): void {
            root.hideMemory();
        }
    }

    Timer {
        id: screenshotTimer
        interval: 6000
        running: root.screenshotVisible && !root.screenshotHovered
        onTriggered: root.screenshotVisible = false
    }

    IpcHandler {
        target: "screenshot"

        function open(path: string): void {
            root.showScreenshot(path);
        }

        function hide(): void {
            root.hideScreenshot();
        }
    }

    IpcHandler {
        target: "gesture"

        function swipeUp(): void {
            if (root.activeOverlay === "")
                root.showLauncher();
            else if (!root.launcherVisible)
                root.activeOverlay = "";
        }

        function swipeDown(): void {
            if (root.activeOverlay === "")
                root.show(root.controlCenter);
            else if (!root.controlCenterVisible)
                root.activeOverlay = "";
        }
    }

    IpcHandler {
        target: "statusbar"

        function hide(): void {
            root.statusBarHovered = false;
            root.statusBarHidden = true;
        }

        function unhide(): void {
            root.statusBarHidden = false;
        }
    }

    IpcHandler {
        target: "dev"

        function toggle(): void {
            root.toggleDev();
        }

        function hide(): void {
            root.hideDev();
        }
    }

    IpcHandler {
        target: "keybinds"

        function toggle(): void {
            root.toggleKeybinds();
        }

        function hide(): void {
            root.hideKeybinds();
        }
    }

    IpcHandler {
        target: "workspaces"

        function toggle(): void {
            root.toggleWorkspaces();
        }

        function hide(): void {
            root.hideWorkspaces();
        }
    }

    IpcHandler {
        target: "controlcenter"

        function toggle(): void {
            root.toggleControlCenter();
        }
    }

    IpcHandler {
        target: "utilitycenter"

        function toggle(): void {
            root.toggleUtilityCenter();
        }

        function showPage(page: string): void {
            root.utilityPage = page;
            root.show(root.utilityCenter);
        }

        function getVisible(): bool {
            return root.utilityCenterVisible;
        }
    }

    IpcHandler {
        target: "settings"

        function toggle(): void {
            if (root.settingsVisible)
                root.hideSettings();
            else
                root.showSettings();
        }
    }
}
