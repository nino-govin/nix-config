import QtQuick
import "../../components/common"
import "../../components/state"
import "../../components/theme"
import "../../services"

Item {
    id: root

    readonly property string kind: OverlayState.osdKind
    readonly property bool lockKind: kind === "capsLock" || kind === "numLock"
    readonly property bool lockOn: kind === "numLock"
        ? KeyboardLayoutService.numLock : KeyboardLayoutService.capsLock
    readonly property real value: kind === "brightness" ? BrightnessService.brightness
        : kind === "microphone" ? AudioService.microphoneVolume
        : AudioService.volume
    readonly property bool muted: kind === "brightness" ? BrightnessService.dimmed
        : kind === "microphone" ? AudioService.microphoneMuted
        : AudioService.muted
    readonly property string icon: kind === "brightness"
        ? (muted ? Icons.brightnessLow : Icons.brightness)
        : kind === "microphone"
            ? (muted ? Icons.microphoneOff : Icons.microphone)
            : (muted ? Icons.volumeOff : Icons.volume)
    property real displayedValue: value

    Behavior on displayedValue {
        SmoothedAnimation { velocity: ShellMetrics.continuousMotionVelocity }
    }

    Row {
        visible: !root.lockKind
        anchors {
            left: parent.left
            leftMargin: 20
            right: parent.right
            rightMargin: 20
            top: parent.top
            topMargin: 18
        }
        height: 36
        spacing: 14

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            text: root.icon
            color: root.muted ? Theme.mutedTextColor : Theme.primaryTextColor
            font.family: Typography.nerdIconFontFamily
            font.pixelSize: 20
            horizontalAlignment: Text.AlignHCenter
        }

        Rectangle {
            id: track

            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 24 - percentage.width - parent.spacing * 2
            height: 8
            radius: height / 2
            color: Theme.surfaceBorderColor

            Rectangle {
                width: Math.max(height, track.width * Math.min(1, root.displayedValue))
                height: parent.height
                radius: parent.radius
                color: root.muted ? Theme.mutedTextColor : Theme.accentColor

                Behavior on color {
                    MotionColorAnimation { type: MotionAnimation.FastEffects }
                }
            }
        }

        Text {
            id: percentage

            anchors.verticalCenter: parent.verticalCenter
            width: 40
            text: Math.round(root.value * 100) + "%"
            color: root.muted ? Theme.mutedTextColor : Theme.primaryTextColor
            font.family: Typography.bodyFontFamily
            font.pixelSize: 14
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignRight
        }
    }

    Item {
        visible: root.lockKind
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            topMargin: 18
        }
        height: 36

        Row {
            anchors.centerIn: parent
            spacing: 14

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: keyLabel.implicitWidth + 20
                height: 30
                radius: ShellMetrics.radiusSmall
                color: root.lockOn ? Theme.accentColor : Theme.selectedSurfaceColor
                border.width: 1
                border.color: root.lockOn ? Theme.accentColor : Theme.outlineVariantColor

                Behavior on color {
                    MotionColorAnimation { type: MotionAnimation.FastEffects }
                }

                Rectangle {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        margins: 1
                    }
                    height: 3
                    radius: parent.radius
                    color: Qt.rgba(0, 0, 0, 0.18)
                }

                Text {
                    id: keyLabel

                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1
                    text: root.kind === "numLock" ? "Num" : "⇪ Caps"
                    color: root.lockOn ? Theme.accentTextColor : Theme.primaryTextColor
                    font.family: Typography.bodyFontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.kind === "numLock" ? "Num Lock" : "Caps Lock"
                color: Theme.primaryTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.lockOn ? "on" : "off"
                color: root.lockOn ? Theme.accentColor : Theme.mutedTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 15
                font.weight: Font.Medium
            }
        }
    }
}
