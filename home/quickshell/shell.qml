//@ pragma IconTheme Papirus-Dark
import Quickshell
import QtQuick
import "components/core"
import "components/state"
import "components/theme"
import "components/windows"
import "integrations"
import "services"
import "widgets/clawd"
import "widgets/statusbar"

ShellRoot {
    id: shellRoot

    readonly property var desktopScreens: Quickshell.screens
        .filter(screen => screen.name !== CastService.virtualOutput)

    Component.onCompleted: {
        ThemeExportService.initialize();
        GreeterSyncService.sync();
        ClawdSoundService.initialize();
    }

    Binding {
        target: NetworkService
        property: "scanningRequested"
        value: OverlayState.utilityCenterVisible
            && OverlayState.utilityPage === "wifi"
    }

    Binding {
        target: AudioDeviceService
        property: "active"
        value: OverlayState.controlCenterVisible
    }

    Binding {
        target: CavaService
        property: "active"
        value: OverlayState.controlCenterVisible
    }

    Binding {
        target: BatteryService
        property: "panelOpen"
        value: OverlayState.activeOverlay !== ""
    }

    Connections {
        target: BatteryService

        function onAcOnlineChanged(): void {
            if (!BatteryService.acOnline)
                IdleInhibitService.resume();
        }
    }

    Binding {
        target: MagnifierService
        property: "locked"
        value: LockState.locked
    }

    Binding {
        target: MagnifierService
        property: "rimColor"
        value: Theme.withOpacity(Theme.accentColor, 0.9)
    }

    Binding {
        target: BluetoothService
        property: "scanningRequested"
        value: OverlayState.utilityCenterVisible
            && OverlayState.utilityPage === "bluetooth"
    }

    Binding {
        target: CastService
        property: "discoveryRequested"
        value: OverlayState.utilityCenterVisible
            && OverlayState.utilityPage === "cast"
    }

    Variants {
        model: Quickshell.screens

        LockTransitionOverlay {}
    }

    LockScreen {}

    Variants {
        model: Quickshell.screens

        WallpaperLayer {}
    }

    Variants {
        model: shellRoot.desktopScreens

        WallpaperPickerWindow {}
    }

    SettingsWindow {}

    Variants {
        model: shellRoot.desktopScreens

        WorkspaceOverviewWindow {}
    }

    Variants {
        model: shellRoot.desktopScreens

        FloatingWidgetLayer {}
    }

    Variants {
        model: shellRoot.desktopScreens

        ScreenOverlay {}
    }

    ClawdAttentionWindow {}

    PolkitWindow {}

    KeycastWindow {}

    Variants {
        model: Quickshell.screens

        ClickRippleWindow {}
    }

    Variants {
        model: Quickshell.screens

        IdleWarningWindow {}
    }

    Variants {
        model: shellRoot.desktopScreens

        StatusBar {}
    }
}
