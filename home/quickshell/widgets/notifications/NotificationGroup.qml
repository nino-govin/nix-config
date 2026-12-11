import Quickshell
import Quickshell.Widgets
import QtQuick
import "../../components/common"
import "../../components/theme"
import "../../services"

Item {
    id: root

    required property string appName
    readonly property var items: NotificationService.group(appName).items
    readonly property int count: items.length
    readonly property bool grouped: count > 1
    readonly property bool expanded: grouped && NotificationService.isExpanded(appName)
    readonly property int ghostCount: grouped && !expanded ? Math.min(2, count - 1) : 0
    readonly property real ghostStep: 7

    implicitHeight: (grouped ? header.height + 6 : 0) + cards.implicitHeight
        + ghostCount * ghostStep

    Behavior on implicitHeight {
        MotionAnimation {
            group: "notification"
            type: MotionAnimation.FastSpatial
        }
    }

    Item {
        id: header

        width: parent.width
        height: 28
        visible: root.grouped

        ClippingRectangle {
            id: appIcon

            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            radius: ShellMetrics.radiusSmall
            color: Theme.selectedSurfaceColor

            IconImage {
                anchors.fill: parent
                anchors.margins: 3
                source: root.count > 0 ? root.items[0].icon : ""
                visible: source !== ""
            }

            Text {
                anchors.centerIn: parent
                visible: root.count === 0 || root.items[0].icon === ""
                text: Icons.notifications
                color: Theme.accentColor
                font.family: Typography.nerdIconFontFamily
                font.pixelSize: 11
            }
        }

        Text {
            id: appLabel

            anchors.left: appIcon.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - 160)
            text: root.appName
            color: Theme.primaryTextColor
            font.family: Typography.bodyFontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Rectangle {
            anchors.left: appLabel.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(height, countLabel.implicitWidth + 12)
            height: 18
            radius: height / 2
            color: Theme.accentColor

            Text {
                id: countLabel

                anchors.centerIn: parent
                text: root.count
                color: Theme.accentTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 10
                font.weight: Font.Bold
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Rectangle {
                width: 26
                height: 26
                radius: ShellMetrics.radiusSmall
                color: expandHover.hovered ? Theme.hoverSurfaceColor : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: Icons.chevronDown
                    color: Theme.secondaryTextColor
                    font.family: Typography.nerdIconFontFamily
                    font.pixelSize: 14
                    rotation: root.expanded ? 180 : 0

                    Behavior on rotation {
                        MotionAnimation { type: MotionAnimation.FastSpatial }
                    }
                }

                HoverHandler {
                    id: expandHover

                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: NotificationService.toggleExpanded(root.appName)
                }
            }

            Rectangle {
                width: 26
                height: 26
                radius: ShellMetrics.radiusSmall
                color: clearHover.hovered ? Theme.hoverSurfaceColor : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: Icons.close
                    color: clearHover.hovered ? Theme.dangerColor : Theme.mutedTextColor
                    font.family: Typography.nerdIconFontFamily
                    font.pixelSize: 14
                }

                HoverHandler {
                    id: clearHover

                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: NotificationService.clearApp(root.appName)
                }
            }
        }
    }

    Repeater {
        model: root.ghostCount

        Rectangle {
            required property int index

            x: (index + 1) * 10
            y: (root.grouped ? header.height + 6 : 0) + Math.max(0, cards.implicitHeight - 20)
                + (index + 1) * root.ghostStep
            width: root.width - (index + 1) * 20
            height: 20
            radius: ShellMetrics.radiusLarge
            color: Theme.panelSurfaceColor
            opacity: 0.7 - index * 0.25
            z: -1 - index
        }
    }

    Column {
        id: cards

        y: root.grouped ? header.height + 6 : 0
        width: parent.width
        spacing: 8

        add: Transition {
            MotionAnimation {
                group: "notification"
                type: MotionAnimation.FastEffects
                property: "opacity"
                from: 0
                to: 1
            }
        }

        move: Transition {
            MotionAnimation {
                group: "notification"
                property: "y"
            }
        }

        Repeater {
            model: ScriptModel {
                objectProp: "uid"
                values: root.expanded ? root.items : root.items.slice(0, 1)
            }

            Item {
                id: entry

                required property var modelData

                width: cards.width
                height: card.implicitHeight

                Connections {
                    target: entry.modelData.notification

                    function onClosed(reason) {
                        NotificationService.removeById(entry.modelData.notificationId);
                    }
                }

                NotificationCard {
                    id: card

                    anchors.fill: parent
                    notificationId: entry.modelData.notificationId
                    appName: entry.modelData.appName
                    summary: entry.modelData.summary
                    body: entry.modelData.body
                    iconSource: entry.modelData.icon
                    receivedAt: entry.modelData.receivedAt
                    notification: entry.modelData.notification
                    popup: false
                    onCloseRequested: notificationId =>
                        NotificationService.dismissById(notificationId)
                    onActionRequested: (notificationId, actionIdentifier) =>
                        NotificationService.invokeAction(notificationId, actionIdentifier)
                }

                TapHandler {
                    enabled: root.grouped && !root.expanded && !card.hasDefaultAction
                    onTapped: NotificationService.toggleExpanded(root.appName)
                }
            }
        }
    }
}
