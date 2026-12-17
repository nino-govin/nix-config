import Quickshell
import Quickshell.Wayland
import QtQuick
import "../common"
import "../state"
import "../theme"

PanelWindow {
    id: root

    required property var modelData
    readonly property bool shown: OverlayState.idleWarningVisible && !LockState.locked
    property int remaining: OverlayState.idleWarningSeconds

    screen: modelData
    visible: shown || veil.opacity > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "idle-warning"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    mask: Region {}

    function restart() {
        remaining = OverlayState.idleWarningSeconds;
        countdown.restart();
        fadeOut.stop();
        fadeIn.restart();
    }

    Connections {
        target: OverlayState

        function onIdleWarningSerialChanged() {
            if (root.shown)
                root.restart();
        }

        function onIdleWarningVisibleChanged() {
            if (!OverlayState.idleWarningVisible) {
                countdown.stop();
                fadeIn.stop();
                fadeOut.restart();
                clearVeil.restart();
            }
        }
    }

    onShownChanged: {
        if (!shown) {
            countdown.stop();
            fadeIn.stop();
            fadeOut.restart();
            clearVeil.restart();
        }
    }

    Timer {
        id: clearVeil

        interval: 400
        onTriggered: {
            if (!root.shown) {
                fadeIn.stop();
                fadeOut.stop();
                veil.opacity = 0;
            }
        }
    }

    Timer {
        id: countdown

        interval: 1000
        repeat: true
        onTriggered: root.remaining = Math.max(0, root.remaining - 1)
    }

    Rectangle {
        id: veil

        anchors.fill: parent
        color: "black"
        opacity: 0

        NumberAnimation {
            id: fadeIn

            target: veil
            property: "opacity"
            to: 0.6
            duration: OverlayState.idleWarningSeconds * 1000
            easing.type: Easing.InQuad
        }

        NumberAnimation {
            id: fadeOut

            target: veil
            property: "opacity"
            to: 0
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        id: card

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.16 + (root.shown ? 0 : -24)
        width: content.implicitWidth + 48
        height: 72
        radius: height / 2
        color: Theme.panelSurfaceColor
        border.color: Theme.surfaceBorderColor
        border.width: 1
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.94

        Behavior on opacity {
            MotionAnimation { type: MotionAnimation.DefaultEffects }
        }

        Behavior on scale {
            MotionAnimation { type: MotionAnimation.DefaultSpatial }
        }

        Behavior on anchors.bottomMargin {
            MotionAnimation { type: MotionAnimation.DefaultSpatial }
        }

        Row {
            id: content

            anchors.centerIn: parent
            spacing: 16

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 44

                StatusRing {
                    anchors.fill: parent
                    ringWidth: 3
                    ringColor: Theme.accentColor
                    backgroundColor: Theme.withOpacity(Theme.primaryTextColor, 0.12)
                    value: root.remaining / OverlayState.idleWarningSeconds
                }

                Text {
                    anchors.centerIn: parent
                    text: root.remaining
                    color: Theme.primaryTextColor
                    font.family: Typography.bodyFontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Row {
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Icons.sleep
                        color: Theme.accentColor
                        font.family: Typography.nerdIconFontFamily
                        font.pixelSize: 16
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Screen turning off"
                        color: Theme.primaryTextColor
                        font.family: Typography.bodyFontFamily
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                }

                Text {
                    text: "Move the mouse or press a key to stay awake"
                    color: Theme.secondaryTextColor
                    font.family: Typography.bodyFontFamily
                    font.pixelSize: 12
                }
            }
        }
    }
}
