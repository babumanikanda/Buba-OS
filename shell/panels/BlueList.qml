import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services

// Bluetooth devices in reach. Used by quick settings and by Settings.
Column {
    id: root
    property real tall: 300
    readonly property bool powered: Blue.on
    spacing: 8
    onPoweredChanged: Blue.scan(true)     // also when it is switched on from this page
    Component.onCompleted: { Blue.error = ""; Blue.scan(true); }
    Component.onDestruction: Blue.scan(false)
    Txt { visible: Blue.error; width: root.width; text: Blue.error; color: Theme.bad; font.pixelSize: Theme.small; wrapMode: Text.Wrap }
    Txt { visible: Blue.devices.length === 0; width: root.width; height: 60; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; text: !Blue.adapter ? "No Bluetooth adapter found" : Blue.on ? "Looking for devices" : "Bluetooth is off" }
    ListView {
        width: root.width; height: Math.min(root.tall, contentHeight); clip: true
        model: ScriptModel { values: Blue.devices }
        delegate: Pressable {
            id: dev
            required property var modelData
            width: root.width; height: 44; label: modelData.name
            onClicked: Blue.choose(modelData)
            Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; name: dev.modelData.connected ? "bluetooth-connected" : "bluetooth"; color: dev.modelData.connected ? Theme.accent : Theme.text }
            Txt { x: 40; width: root.width - 158; height: 44; text: dev.modelData.name; strong: dev.modelData.connected }
            Txt { anchors { right: parent.right; rightMargin: 10 } height: 44; color: Theme.dim; font.pixelSize: Theme.small
                  text: dev.modelData.pairing ? "Pairing" : dev.modelData.connected ? (dev.modelData.batteryAvailable ? Math.round(dev.modelData.battery * 100) + "%" : "Connected") : dev.modelData.paired ? "Paired" : "New" }
        }
    }
}
