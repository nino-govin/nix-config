import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import "../state"
import "../theme"
import "../../services"
import "../../widgets/keybinds"

PanelWindow {
    id: root

    readonly property bool shown: KeycastService.enabled && KeycastService.entries.count > 0
        && !LockState.locked && !OverlayState.polkitVisible

    screen: Quickshell.screens.find(candidate => Hyprland.focusedMonitor
        && candidate.name === Hyprland.focusedMonitor.name) || Quickshell.screens[0]
    visible: KeycastService.enabled
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "keycast"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors.bottom: true
    margins.bottom: 120
    implicitWidth: 900
    implicitHeight: 56

    mask: Region {}

    ListView {
        id: list

        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, contentWidth)
        height: parent.height
        orientation: ListView.Horizontal
        spacing: 10
        interactive: false
        opacity: root.shown ? 1 : 0
        model: KeycastService.entries

        Behavior on opacity {
            NumberAnimation { duration: 160 }
        }

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 140 }
                NumberAnimation { property: "scale"; from: 0.8; to: 1; duration: 220; easing.type: Easing.OutBack }
            }
        }

        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0; duration: 220 }
                NumberAnimation { property: "scale"; to: 0.85; duration: 220 }
            }
        }

        displaced: Transition {
            NumberAnimation { property: "x"; duration: 220; easing.type: Easing.OutCubic }
        }

        delegate: Rectangle {
            id: pill

            required property string combo
            required property int repeat
            readonly property var keys: combo.split("\u0001")

            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            width: content.implicitWidth + 20
            height: 44
            radius: height / 2
            color: Theme.withOpacity(Theme.panelSurfaceColor, 0.95)
            border.color: Theme.surfaceBorderColor
            border.width: 1

            Row {
                id: content

                anchors.centerIn: parent
                spacing: 6

                Repeater {
                    model: pill.keys

                    Row {
                        required property string modelData
                        required property int index

                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: index > 0
                            text: "+"
                            color: Theme.mutedTextColor
                            font.family: Typography.bodyFontFamily
                            font.pixelSize: 13
                        }

                        KeyCap {
                            anchors.verticalCenter: parent.verticalCenter
                            key: modelData
                            implicitHeight: 28
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pill.repeat > 1
                    text: "×" + pill.repeat
                    color: Theme.accentColor
                    font.family: Typography.bodyFontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}
