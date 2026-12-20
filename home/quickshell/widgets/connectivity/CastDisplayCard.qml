import QtQuick
import QtQuick.Layouts
import "../../components/theme"
import "../../services"

Rectangle {
    id: root

    required property var modelData
    readonly property bool current: CastService.casting && CastService.streamUuid === modelData.uuid
    readonly property bool busy: CastService.casting && !current
    readonly property string statusText: {
        if (!current)
            return "Available";
        if (CastService.starting)
            return "Connecting…";
        return CastService.streamExtended ? "Extending desktop" : "Mirroring screen";
    }

    signal activationRequested(var display)

    height: 54
    radius: ShellMetrics.radiusMedium
    color: current ? Theme.selectedSurfaceColor : Theme.panelSurfaceColor
    opacity: busy ? 0.5 : 1

    RowLayout {
        anchors {
            fill: parent
            margins: 9
        }
        spacing: 9

        Rectangle {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            radius: ShellMetrics.radiusSmall
            color: root.current ? Theme.accentColor : Theme.selectedSurfaceColor

            Text {
                anchors.centerIn: parent
                text: Icons.screenShare
                color: root.current ? Theme.accentTextColor : Theme.accentColor
                font.family: Typography.nerdIconFontFamily
                font.pixelSize: 16
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.modelData.name
                color: Theme.primaryTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 12
                font.weight: root.current ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }

            Text {
                text: root.statusText
                color: root.current ? Theme.successColor : Theme.mutedTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 9
            }
        }

        Text {
            visible: root.current
            text: Icons.close
            color: stopHover.hovered ? Theme.dangerColor : Theme.mutedTextColor
            font.family: Typography.nerdIconFontFamily
            font.pixelSize: 13

            HoverHandler {
                id: stopHover
                cursorShape: Qt.PointingHandCursor
            }
        }
    }

    HoverHandler { cursorShape: root.busy ? Qt.ArrowCursor : Qt.PointingHandCursor }
    TapHandler {
        enabled: !root.busy
        onTapped: root.activationRequested(root.modelData)
    }
}
