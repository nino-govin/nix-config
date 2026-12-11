import QtQuick
import ".."
import "../../../services"

Column {
    width: parent ? parent.width : 0
    spacing: 12

    SettingsGroup {
        SettingsChoiceRow {
            width: parent.width
            title: "Placement"
            detail: "Lens beside the cursor with a reticle, or right on it (Super+Alt+Z)"
            value: SettingsService.draftValue("magnifierPlacement")
            options: [
                { value: "beside", label: "Beside cursor" },
                { value: "centered", label: "On cursor" }
            ]
            showSeparator: true
            onValueRequested: value => SettingsService.setDraftValue("magnifierPlacement", value)
        }
        SettingsToggleRow {
            width: parent.width
            title: "Hide cursor"
            detail: "Hide the pointer while the lens sits on it (Super+Ctrl+Z)"
            checked: SettingsService.draftValue("magnifierHideCursor")
            showSeparator: true
            onToggleRequested: SettingsService.setDraftValue("magnifierHideCursor", !checked)
        }
        SettingsSliderRow {
            width: parent.width
            title: "Zoom"
            detail: "Magnification; Super+scroll or Super+pinch while open"
            value: SettingsService.draftValue("magnifierZoom")
            minimum: 1.5; maximum: 16; step: 0.5; decimals: 1; suffix: "×"
            showSeparator: true
            onValueRequested: value => SettingsService.setDraftValue("magnifierZoom", value)
        }
        SettingsSliderRow {
            width: parent.width
            title: "Size"
            detail: "Lens radius; Super+Shift+scroll or Super+Shift+pinch while open"
            value: SettingsService.draftValue("magnifierRadius")
            minimum: 80; maximum: 400; step: 10; decimals: 0; suffix: " px"
            onValueRequested: value => SettingsService.setDraftValue("magnifierRadius", value)
        }
    }

    SettingsGroup {
        SettingsSliderRow {
            width: parent.width
            title: "Fisheye"
            detail: "Barrel distortion toward the rim; the center stays sharp"
            value: SettingsService.draftValue("magnifierFisheye")
            minimum: 0; maximum: 1; step: 0.05; decimals: 2
            showSeparator: true
            onValueRequested: value => SettingsService.setDraftValue("magnifierFisheye", value)
        }
        SettingsSliderRow {
            width: parent.width
            title: "Chromatic aberration"
            detail: "Color fringing near the edge of the glass"
            value: SettingsService.draftValue("magnifierAberration")
            minimum: 0; maximum: 1; step: 0.05; decimals: 2
            showSeparator: true
            onValueRequested: value => SettingsService.setDraftValue("magnifierAberration", value)
        }
        SettingsToggleRow {
            width: parent.width
            title: "Pixel grid"
            detail: "Outline individual pixels above 6× zoom"
            checked: SettingsService.draftValue("magnifierPixelGrid")
            onToggleRequested: SettingsService.setDraftValue("magnifierPixelGrid", !checked)
        }
    }

    SettingsGroup {
        SettingsToggleRow {
            width: parent.width
            title: "Color picker"
            detail: "Show the hex color under the lens center; Super+C copies it"
            checked: SettingsService.draftValue("magnifierPicker")
            showSeparator: true
            onToggleRequested: SettingsService.setDraftValue("magnifierPicker", !checked)
        }
        SettingsToggleRow {
            width: parent.width
            title: "Coordinates"
            detail: "Show the position of the pixel under the lens center"
            checked: SettingsService.draftValue("magnifierCoordinates")
            showSeparator: true
            onToggleRequested: SettingsService.setDraftValue("magnifierCoordinates", !checked)
        }
        SettingsToggleRow {
            width: parent.width
            title: "Ruler"
            detail: "Super+R sets an anchor and measures to the cursor; press again to clear"
            checked: SettingsService.draftValue("magnifierRuler")
            onToggleRequested: SettingsService.setDraftValue("magnifierRuler", !checked)
        }
    }

    SettingsGroup {
        SettingsToggleRow {
            width: parent.width
            title: "Hide in screenshots"
            detail: "Keep the lens out of screenshots, recordings and screen sharing"
            checked: SettingsService.draftValue("magnifierHideInScreenshots")
            onToggleRequested: SettingsService.setDraftValue("magnifierHideInScreenshots", !checked)
        }
    }
}
