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
        model: Quickshell.screens

        WallpaperPickerWindow {}
    }

    SettingsWindow {}

    Variants {
        model: Quickshell.screens

        WorkspaceOverviewWindow {}
    }

    Variants {
        model: Quickshell.screens

        FloatingWidgetLayer {}
    }

    Variants {
        model: Quickshell.screens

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
        model: Quickshell.screens

        StatusBar {}
    }
}
