import QtQuick
import QtQuick.Layouts
import "../../components/theme"
import "../../services"
import "../utilitycenter"

Item {
    id: root

    readonly property var entries: {
        const found = CastService.displays;
        if (!CastService.casting || found.some(item => item.uuid === CastService.streamUuid))
            return found;
        return [{ uuid: CastService.streamUuid, name: CastService.streamName }].concat(found);
    }
    readonly property string statusText: {
        if (CastService.lastError !== "")
            return CastService.lastError;
        if (CastService.casting)
            return CastService.starting ? "Connecting to " + CastService.streamName + "…"
                : "Casting to " + CastService.streamName;
        return "Searching for displays…";
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        ConnectivityHeader {
            icon: Icons.screenShare
            title: CastService.casting ? "Casting" : "Cast"
            statusText: root.statusText
            statusColor: CastService.lastError !== "" ? Theme.dangerColor : Theme.mutedTextColor
            active: CastService.casting
            toggleEnabled: CastService.casting
            onToggleRequested: CastService.stop()
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            Layout.maximumHeight: 34
            spacing: 8
            enabled: !CastService.casting
            opacity: enabled ? 1 : 0.5

            QuickActionButton {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                icon: Icons.display
                label: "Mirror"
                active: SettingsService.castMode === "mirror"
                onClicked: SettingsService.setValue("castMode", "mirror")
            }

            QuickActionButton {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                icon: Icons.displays
                label: "Extend"
                active: SettingsService.castMode === "extend"
                onClicked: SettingsService.setValue("castMode", "extend")
            }
        }

        ListView {
            id: displayList

            Layout.fillWidth: true
            Layout.fillHeight: true
            model: root.entries
            spacing: 7
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            delegate: CastDisplayCard {
                width: displayList.width
                onActivationRequested: display => CastService.toggle(display.uuid, display.name)
            }

            Text {
                anchors.centerIn: parent
                visible: root.entries.length === 0
                width: parent.width - 32
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "No display found.\nTurn on screen mirroring on the TV."
                color: Theme.mutedTextColor
                font.family: Typography.bodyFontFamily
                font.pixelSize: 12
            }
        }
    }
}
