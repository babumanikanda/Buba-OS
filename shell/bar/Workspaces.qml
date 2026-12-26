import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.theme
import qs.kit

// Dots for the workspaces of this screen. The active one is wide and accent.
Row {
    id: root
    required property string screen
    readonly property var shown: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === screen).sort((a, b) => a.id - b.id)
    spacing: 2
    height: parent.height
    Repeater {
        model: ScriptModel { values: root.shown }
        Pressable {
            id: ws
            required property var modelData
            height: 28; width: w.value
            anchors.verticalCenter: parent.verticalCenter
            hover: "transparent"; radius: 14
            label: "Workspace " + modelData.id
            onClicked: modelData.activate()
            Spring { id: w; to: ws.modelData.active ? 34 : 18; up: "follow"; down: "follow" }
            Rectangle {
                anchors.centerIn: parent
                height: 8; radius: 4; width: parent.width - 10
                color: ws.modelData.active ? Theme.accent : ws.modelData.urgent ? Theme.warn : ws.hovered ? Theme.dim : Theme.faint
                Behavior on color { ColorAnimation { duration: 140 } }
            }
        }
    }
}
