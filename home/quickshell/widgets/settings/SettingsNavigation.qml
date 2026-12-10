import QtQuick
import "../../components/common"
import "../../components/theme"

Rectangle {
    id: root

    required property string currentSection
    signal sectionRequested(string section)

    readonly property var items: [
        { key: "userinfo", label: "User info", icon: "󰀄" },
        { key: "appearance", label: "Appearance", icon: "󰍹" },
        { key: "colors", label: "Colors", icon: Icons.colorScheme },
        { key: "launcher", label: "Launcher", icon: "󰍉" },
        { key: "wallpaper", label: "Wallpaper", icon: Icons.wallpaper },
        { key: "bar", label: "Status bar", icon: "󰍜" },
        { key: "behavior", label: "Behavior", icon: "󰒓" },
        { key: "session", label: "Session", icon: "󰌾" },
        { key: "widgets", label: "Floating widgets", icon: "󰖲" },
        { key: "clawd", label: "Clawd", icon: "󰚩" },
        { key: "magnifier", label: "Magnifier", icon: "󰛭" },
        { key: "animations", label: "Animations", icon: "󰔎" },
        { key: "integrations", label: "Integrations", icon: "󰌹" },
        { key: "about", label: "About", icon: "󰋼" }
    ]
    readonly property int currentIndex: items.findIndex(
        item => item.key === currentSection)
    readonly property real itemHeight: 46
    readonly property real itemSpacing: 3
    readonly property real selectionY: Math.max(0, currentIndex)
        * (itemHeight + itemSpacing)

    radius: ShellMetrics.radiusExtraLarge
    color: Theme.panelSurfaceColor
    clip: true

    Flickable {
        id: navScroller
        anchors {
            fill: parent
            topMargin: 12
            bottomMargin: 12
            leftMargin: 10
            rightMargin: 10
        }
        contentHeight: navColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Rectangle {
            id: selectionHighlight
            y: root.selectionY
            width: parent.width
            height: root.itemHeight
            radius: ShellMetrics.radiusMedium
            color: Theme.selectedSurfaceColor
            opacity: root.currentIndex >= 0 ? 1 : 0

            Behavior on y {
                MotionAnimation { type: MotionAnimation.FastSpatial }
            }
        }

        Column {
            id: navColumn
            width: parent.width
            spacing: root.itemSpacing

            Repeater {
                model: root.items

                delegate: Item {
                    id: navItem

                    required property var modelData
                    width: parent.width
                    height: root.itemHeight

                    Rectangle {
                        anchors.fill: parent
                        radius: ShellMetrics.radiusMedium
                        color: Theme.hoverSurfaceColor
                        opacity: navHover.hovered
                            && root.currentSection !== navItem.modelData.key ? 1 : 0
                    }

                    Item {
                        id: iconSlot
                        anchors {
                            left: parent.left
                            leftMargin: 13
                            verticalCenter: parent.verticalCenter
                        }
                        width: 26
                        height: 26

                        Text {
                            anchors.fill: parent
                            text: navItem.modelData.icon
                            color: root.currentSection === navItem.modelData.key
                                ? Theme.accentColor : Theme.secondaryTextColor
                            font.family: Typography.nerdIconFontFamily
                            font.pixelSize: 16
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    Text {
                        anchors {
                            left: iconSlot.right
                            right: parent.right
                            leftMargin: 12
                            rightMargin: 13
                            verticalCenter: parent.verticalCenter
                        }
                        text: navItem.modelData.label
                        color: root.currentSection === navItem.modelData.key
                            ? Theme.primaryTextColor : Theme.secondaryTextColor
                        font.family: Typography.bodyFontFamily
                        font.pixelSize: 13
                        font.weight: root.currentSection === navItem.modelData.key
                            ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }

                    HoverHandler {
                        id: navHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        onTapped: root.sectionRequested(navItem.modelData.key)
                    }
                }
            }
        }
    }
}
