import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services

// Anything that ends the session needs a second press.
Row {
    id: root
    property string armed: ""
    spacing: 8
    focus: true
    Component.onCompleted: rep.itemAt(0).forceActiveFocus()
    Timer { id: disarm; interval: 3000; onTriggered: root.armed = "" }
    Repeater {
        id: rep
        model: [
            { id: "lock", icon: "lock", text: "Lock", cmd: ["loginctl", "lock-session"] },
            { id: "sleep", icon: "moon-star", text: "Sleep", cmd: ["systemctl", "suspend"] },
            { id: "exit", icon: "log-out", text: "Log out", cmd: ["buba", "exit"], ask: true },
            { id: "restart", icon: "rotate-ccw", text: "Restart", cmd: ["systemctl", "reboot"], ask: true },
            { id: "off", icon: "power", text: "Shut down", cmd: ["systemctl", "poweroff"], ask: true }
        ]
        Pressable {
            required property var modelData
            required property int index
            readonly property bool ready: root.armed === modelData.id
            width: 92; height: 92; radius: Theme.rCard
            base: ready ? Theme.accent : Theme.card
            hover: ready ? Theme.accent : Theme.track
            label: modelData.text
            Keys.onLeftPressed: rep.itemAt((index + 4) % 5).forceActiveFocus()
            Keys.onRightPressed: rep.itemAt((index + 1) % 5).forceActiveFocus()
            onClicked: {
                if (modelData.ask && !ready) { root.armed = modelData.id; disarm.restart(); return; }
                Ui.close();
                Quickshell.execDetached(modelData.cmd);
            }
            Column {
                anchors.centerIn: parent; spacing: 10
                Icon { name: modelData.icon; size: 24; color: ready ? Theme.accentInk : Theme.text; anchors.horizontalCenter: parent.horizontalCenter }
                Txt { text: ready ? "Press again" : modelData.text; font.pixelSize: Theme.small; strong: ready; color: ready ? Theme.accentInk : Theme.text; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
}
