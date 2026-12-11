import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import "../common"
import "../state"
import "../theme"
import "../../services"

PanelWindow {
    id: root

    readonly property var flow: agent.flow
    readonly property bool shown: agent.isActive && flow !== null && !LockState.locked
    property string message: ""
    property string actionId: ""
    property string prompt: ""
    property string feedback: ""
    property bool feedbackIsError: false
    property bool responseVisible: false
    property bool passwordVisible: false
    property bool submitting: false
    property real shakeOffset: 0

    function capture() {
        if (!flow)
            return;
        message = flow.message;
        actionId = flow.actionId;
        prompt = flow.inputPrompt.replace(/:\s*$/, "");
        responseVisible = flow.responseVisible;
        feedback = flow.supplementaryMessage || (flow.failed ? "Wrong password, try again" : "");
        feedbackIsError = flow.supplementaryMessage ? flow.supplementaryIsError : flow.failed;
    }

    function submit() {
        if (!flow || !flow.isResponseRequired || submitting)
            return;
        submitting = true;
        flow.submit(passwordInput.text);
        passwordInput.text = "";
    }

    function cancel() {
        if (flow)
            flow.cancelAuthenticationRequest();
    }

    screen: Quickshell.screens.find(candidate => Hyprland.focusedMonitor
        && candidate.name === Hyprland.focusedMonitor.name) || Quickshell.screens[0]
    visible: shown || veil.opacity > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "polkit"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onShownChanged: {
        if (shown) {
            submitting = false;
            passwordVisible = false;
            passwordInput.text = "";
            capture();
            focusTimer.restart();
        }
    }

    Timer {
        id: focusTimer

        interval: 60
        onTriggered: passwordInput.forceActiveFocus()
    }

    PolkitAgent {
        id: agent
    }

    Binding {
        target: OverlayState
        property: "polkitVisible"
        value: root.shown
    }

    Connections {
        target: root.flow
        ignoreUnknownSignals: true

        function onIsResponseRequiredChanged() {
            if (root.flow.isResponseRequired) {
                root.submitting = false;
                root.capture();
                passwordInput.forceActiveFocus();
            }
        }

        function onInputPromptChanged() {
            root.capture();
        }

        function onSupplementaryMessageChanged() {
            root.capture();
        }

        function onAuthenticationFailed() {
            root.submitting = false;
            root.capture();
            shakeAnimation.restart();
        }
    }

    Rectangle {
        id: veil

        anchors.fill: parent
        color: "black"
        opacity: root.shown ? 0.55 : 0

        Behavior on opacity {
            MotionAnimation { type: MotionAnimation.DefaultEffects }
        }

        TapHandler {
            onTapped: passwordInput.forceActiveFocus()
        }
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: Math.min(420, parent.width - 48)
        height: content.implicitHeight + 48
        radius: ShellMetrics.panelRadius
        color: Theme.withOpacity(Theme.panelSurfaceColor, 0.97)
        border.color: Theme.surfaceBorderColor
        border.width: 1
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.94

        transform: Translate { x: root.shakeOffset }

        Behavior on opacity {
            MotionAnimation { type: MotionAnimation.DefaultEffects }
        }

        Behavior on scale {
            MotionAnimation { type: MotionAnimation.DefaultSpatial }
        }

        Column {
            id: content

            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: 24
            }
            spacing: 14

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 56
                height: 56
                radius: width / 2
                color: Theme.selectedSurfaceColor

                Text {
                    anchors.centerIn: parent
                    text: Icons.shield
                    color: Theme.accentColor
                    font.family: Typography.nerdIconFontFamily
                    font.pixelSize: 26
                }
            }

            Column {
                width: parent.width
                spacing: 6

                Text {
                    width: parent.width
                    text: "Authentication required"
                    color: Theme.primaryTextColor
                    font.family: Typography.bodyFontFamily
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    width: parent.width
                    text: root.message
                    color: Theme.secondaryTextColor
                    font.family: Typography.bodyFontFamily
                    font.pixelSize: 13
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    visible: root.actionId !== ""
                    text: root.actionId
                    color: Theme.mutedTextColor
                    font.family: Typography.nerdIconFontFamily
                    font.pixelSize: 10
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideMiddle
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                ClippingRectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    radius: width / 2
                    color: Theme.selectedSurfaceColor

                    Image {
                        id: avatar

                        anchors.fill: parent
                        source: SettingsService.profilePictureSource
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: avatar.status !== Image.Ready
                        text: "󰀄"
                        color: Theme.secondaryTextColor
                        font.family: Typography.nerdIconFontFamily
                        font.pixelSize: 12
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: SettingsService.effectiveDisplayName
                    color: Theme.primaryTextColor
                    font.family: Typography.bodyFontFamily
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }

            Rectangle {
                width: parent.width
                height: 46
                radius: ShellMetrics.radiusLarge
                color: Theme.surfaceContainerColor
                border.width: 1
                border.color: passwordInput.activeFocus ? Theme.accentColor : Theme.surfaceBorderColor

                Behavior on border.color {
                    MotionColorAnimation { type: MotionAnimation.FastEffects }
                }

                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 16
                        verticalCenter: parent.verticalCenter
                    }
                    visible: passwordInput.text.length === 0
                    text: root.submitting ? "Authenticating…" : root.prompt || "Password"
                    color: Theme.mutedTextColor
                    font.family: Typography.bodyFontFamily
                    font.pixelSize: 13
                }

                TextInput {
                    id: passwordInput

                    anchors {
                        left: parent.left
                        right: revealButton.left
                        top: parent.top
                        bottom: parent.bottom
                        leftMargin: 16
                        rightMargin: 8
                    }
                    enabled: !root.submitting
                    color: Theme.primaryTextColor
                    selectionColor: Theme.accentColor
                    selectedTextColor: Theme.accentTextColor
                    font.family: Typography.bodyFontFamily
                    font.pixelSize: 14
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: root.responseVisible || root.passwordVisible
                        ? TextInput.Normal : TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    passwordCharacter: "•"
                    clip: true
                    focus: true

                    onAccepted: root.submit()
                    Keys.onEscapePressed: root.cancel()
                }

                Item {
                    id: revealButton

                    anchors {
                        right: parent.right
                        rightMargin: 5
                        verticalCenter: parent.verticalCenter
                    }
                    width: root.responseVisible ? 0 : 36
                    height: 36
                    visible: !root.responseVisible

                    Text {
                        anchors.centerIn: parent
                        text: root.passwordVisible ? Icons.passwordVisible : Icons.passwordHidden
                        color: Theme.secondaryTextColor
                        font.family: Typography.nerdIconFontFamily
                        font.pixelSize: 16
                    }

                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: {
                            root.passwordVisible = !root.passwordVisible;
                            passwordInput.forceActiveFocus();
                        }
                    }
                }
            }

            Text {
                width: parent.width
                height: 16
                text: root.feedback
                color: root.feedbackIsError ? Theme.dangerColor : Theme.secondaryTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 11
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            Row {
                anchors.right: parent.right
                spacing: 10

                Rectangle {
                    width: cancelLabel.implicitWidth + 32
                    height: 38
                    radius: height / 2
                    color: cancelHover.hovered ? Theme.hoverSurfaceColor : Theme.surfaceContainerColor

                    Behavior on color {
                        MotionColorAnimation { type: MotionAnimation.FastEffects }
                    }

                    Text {
                        id: cancelLabel

                        anchors.centerIn: parent
                        text: "Cancel"
                        color: Theme.primaryTextColor
                        font.family: Typography.bodyFontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                    HoverHandler {
                        id: cancelHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: root.cancel()
                    }
                }

                Rectangle {
                    width: confirmLabel.implicitWidth + 32
                    height: 38
                    radius: height / 2
                    color: confirmHover.hovered ? Theme.accentHoverColor : Theme.accentColor
                    opacity: root.submitting || passwordInput.text.length === 0 ? 0.55 : 1

                    Behavior on color {
                        MotionColorAnimation { type: MotionAnimation.FastEffects }
                    }

                    Behavior on opacity {
                        MotionAnimation { type: MotionAnimation.FastEffects }
                    }

                    Text {
                        id: confirmLabel

                        anchors.centerIn: parent
                        text: "Authenticate"
                        color: Theme.accentTextColor
                        font.family: Typography.bodyFontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    HoverHandler {
                        id: confirmHover

                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: root.submit()
                    }
                }
            }
        }
    }

    SequentialAnimation {
        id: shakeAnimation

        NumberAnimation { target: root; property: "shakeOffset"; to: -12; duration: 55 }
        NumberAnimation { target: root; property: "shakeOffset"; to: 10; duration: 70 }
        NumberAnimation { target: root; property: "shakeOffset"; to: -7; duration: 65 }
        NumberAnimation { target: root; property: "shakeOffset"; to: 4; duration: 60 }
        NumberAnimation { target: root; property: "shakeOffset"; to: 0; duration: 55 }
    }
}
