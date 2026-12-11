import Quickshell
import QtQuick
import QtQuick.Layouts
import "../../components/common"
import "../../components/theme"
import "../../services"

Item {
    id: root

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 30

            Text {
                text: "Notifications"
                color: Theme.primaryTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }

            Text {
                visible: NotificationService.notificationCount > 0
                text: "Clear all"
                color: clearHover.hovered
                    ? Theme.dangerColor
                    : Theme.mutedTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 11

                HoverHandler {
                    id: clearHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler { onTapped: NotificationService.clear() }
            }

            Rectangle {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                Layout.leftMargin: 6
                radius: ShellMetrics.radiusMedium
                color: SettingsService.doNotDisturb ? Theme.accentColor : "transparent"

                Behavior on color {
                    MotionColorAnimation { type: MotionAnimation.FastEffects }
                }

                StateLayer {
                    anchors.fill: parent
                    radius: parent.radius
                    hovered: dndHover.hovered
                    pressed: dndTap.pressed
                    stateColor: SettingsService.doNotDisturb
                        ? Theme.accentTextColor : Theme.surfaceTextColor
                }

                Text {
                    anchors.centerIn: parent
                    text: SettingsService.doNotDisturb ? Icons.notificationsOff : Icons.notifications
                    color: SettingsService.doNotDisturb ? Theme.accentTextColor : Theme.mutedTextColor
                    font.family: Typography.nerdIconFontFamily
                    font.pixelSize: 16
                }

                HoverHandler {
                    id: dndHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    id: dndTap
                    onTapped: NotificationService.toggleDoNotDisturb()
                }
            }
        }

        ListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true
            model: ScriptModel {
                objectProp: "appName"
                values: NotificationService.groups
            }
            spacing: 14
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            remove: Transition {
                MotionAnimation {
                    group: "notification"
                    type: MotionAnimation.FastEffects
                    property: "opacity"
                    to: 0
                }
            }

            removeDisplaced: Transition {
                MotionAnimation {
                    group: "notification"
                    property: "y"
                }
            }

            delegate: NotificationGroup {
                required property var modelData

                width: list.width
                height: implicitHeight
                appName: modelData.appName
            }

            Text {
                anchors.centerIn: parent
                visible: NotificationService.notificationCount === 0
                text: "No notifications"
                color: Theme.mutedTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 13
            }
        }
    }
}
