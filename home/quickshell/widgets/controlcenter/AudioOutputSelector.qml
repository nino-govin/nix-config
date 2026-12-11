import QtQuick
import "../../components/common"
import "../../components/state"
import "../../components/theme"
import "../../services"

Item {
    id: root

    property bool expanded: false

    function iconFor(kind) {
        return kind === "bluetooth" ? Icons.bluetooth
            : kind === "display" ? Icons.display
            : kind === "headphones" ? Icons.headphones
            : Icons.speaker;
    }

    implicitWidth: button.width
    implicitHeight: button.height

    Connections {
        target: OverlayState

        function onControlCenterVisibleChanged() {
            if (!OverlayState.controlCenterVisible)
                root.expanded = false;
        }
    }

    Rectangle {
        id: button

        width: Math.min(220, buttonContent.implicitWidth + 24)
        height: 32
        radius: height / 2
        color: root.expanded ? Theme.selectedSurfaceColor
            : buttonHover.hovered ? Theme.hoverSurfaceColor
            : Theme.surfaceContainerColor

        Behavior on color {
            MotionColorAnimation { type: MotionAnimation.FastEffects }
        }

        Behavior on width {
            MotionAnimation { type: MotionAnimation.FastSpatial }
        }

        Row {
            id: buttonContent

            anchors.centerIn: parent
            spacing: 7

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.iconFor(AudioDeviceService.currentKind)
                color: Theme.accentColor
                font.family: Typography.nerdIconFontFamily
                font.pixelSize: 15
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 150)
                text: AudioDeviceService.currentLabel
                color: Theme.primaryTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Icons.chevronDown
                color: Theme.secondaryTextColor
                font.family: Typography.nerdIconFontFamily
                font.pixelSize: 12
                rotation: root.expanded ? 180 : 0

                Behavior on rotation {
                    MotionAnimation { type: MotionAnimation.FastSpatial }
                }
            }
        }

        HoverHandler {
            id: buttonHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: root.expanded = !root.expanded
        }
    }

    Rectangle {
        id: menu

        anchors.top: button.bottom
        anchors.topMargin: 6
        anchors.right: button.right
        width: Math.max(button.width, 190)
        height: list.implicitHeight + 12
        radius: ShellMetrics.radiusLarge
        color: Theme.surfaceContainerColor
        border.color: Theme.surfaceBorderColor
        border.width: 1
        visible: opacity > 0
        opacity: root.expanded ? 1 : 0
        scale: root.expanded ? 1 : 0.92
        transformOrigin: Item.TopRight

        Behavior on opacity {
            MotionAnimation { type: MotionAnimation.FastEffects }
        }

        Behavior on scale {
            MotionAnimation { type: MotionAnimation.FastSpatial }
        }

        Behavior on height {
            MotionAnimation { type: MotionAnimation.FastSpatial }
        }

        Column {
            id: list

            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 6
            }
            spacing: 2

            Repeater {
                model: AudioDeviceService.outputs

                Rectangle {
                    id: item

                    required property string key
                    required property string label
                    required property string kind
                    readonly property bool current: key === AudioDeviceService.currentKey

                    width: list.width
                    height: 36
                    radius: ShellMetrics.radiusMedium
                    color: itemHover.hovered ? Theme.hoverSurfaceColor : "transparent"

                    Behavior on color {
                        MotionColorAnimation { type: MotionAnimation.FastEffects }
                    }

                    Text {
                        id: itemIcon

                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.iconFor(item.kind)
                        color: item.current ? Theme.accentColor : Theme.secondaryTextColor
                        font.family: Typography.nerdIconFontFamily
                        font.pixelSize: 15

                        Behavior on color {
                            MotionColorAnimation { type: MotionAnimation.FastEffects }
                        }
                    }

                    Text {
                        anchors.left: itemIcon.right
                        anchors.leftMargin: 10
                        anchors.right: itemCheck.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.label
                        color: Theme.primaryTextColor
                        font.family: Typography.bodyFontFamily
                        font.pixelSize: 13
                        font.weight: item.current ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }

                    Text {
                        id: itemCheck

                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: Icons.check
                        color: Theme.accentColor
                        font.family: Typography.nerdIconFontFamily
                        font.pixelSize: 14
                        opacity: item.current ? 1 : 0
                        scale: item.current ? 1 : 0.6

                        Behavior on opacity {
                            MotionAnimation { type: MotionAnimation.FastEffects }
                        }

                        Behavior on scale {
                            MotionAnimation { type: MotionAnimation.FastSpatial }
                        }
                    }

                    HoverHandler {
                        id: itemHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: {
                            AudioDeviceService.setOutput(item.key);
                            root.expanded = false;
                        }
                    }
                }
            }
        }
    }
}
