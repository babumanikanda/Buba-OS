import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services

// The networks in reach. Used by quick settings and by Settings.
Column {
    id: root
    property var asking: null       // network that waits for its password
    property string error: ""
    property real tall: 300
    signal leaving()                   // another window opens
    spacing: 8
    Component.onCompleted: Net.scan(true)
    Component.onDestruction: Net.scan(false)
    Txt { visible: root.error; width: root.width; text: root.error; color: Theme.bad; font.pixelSize: Theme.small; wrapMode: Text.Wrap }
    Txt { visible: Net.networks.length === 0; width: root.width; height: 60; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; text: !Net.wifi ? "No Wi-Fi adapter found" : Net.wifiOn ? "Looking for networks" : "Wi-Fi is off" }
    ListView {
        width: root.width; height: Math.min(root.tall, contentHeight); clip: true
        model: ScriptModel { values: Net.networks }
        delegate: Pressable {
            id: net
            required property var modelData
            readonly property bool asked: root.asking === modelData
            width: root.width; height: asked ? 92 : 44
            ring: !asked
            label: modelData.name
            onClicked: {
                root.error = "";
                if (modelData.connected) modelData.disconnect();
                else if (modelData.known || Net.isOpen(modelData)) modelData.connect();
                else if (Net.takesPassword(modelData)) root.asking = asked ? null : modelData;
                else root.error = "This network needs more than a password. Use the button below.";
            }
            Connections {
                target: net.modelData
                // NetworkManager keeps a wrong password as saved, so ask again instead of retrying it for ever.
                function onConnectionFailed(reason) {
                    const lost = Net.outOfRange(reason);
                    root.error = lost ? net.modelData.name + " is out of range." : "Could not connect to " + net.modelData.name + ". Check the password.";
                    if (!lost && Net.takesPassword(net.modelData)) root.asking = net.modelData;
                }
            }
            Icon { x: 10; y: 13; name: Net.strengthIcon(net.modelData.signalStrength); color: net.modelData.connected ? Theme.accent : Theme.text }
            Txt { x: 40; width: root.width - 148; height: 44; text: net.modelData.name; strong: net.modelData.connected }
            Txt { anchors { right: parent.right; rightMargin: 10 } height: 44; color: Theme.dim; font.pixelSize: Theme.small
                  text: net.modelData.stateChanging ? "Connecting" : net.modelData.connected ? "Connected" : net.modelData.known ? "Saved" : "" }
            Loader {
                active: net.asked; x: 8; y: 46; width: root.width - 16
                sourceComponent: Field {
                    icon: "lock"; placeholder: "Password"; secret: true
                    Component.onCompleted: input.forceActiveFocus()
                    onAccepted: {
                        root.error = Net.passwordProblem(net.modelData, text);
                        if (root.error) return;
                        net.modelData.connectWithPsk(text);
                        root.asking = null;
                    }
                }
            }
        }
    }
    Btn {
        visible: !!Net.wifi && Net.wifiOn
        quiet: true; icon: "plus"; font_: Theme.small
        text: "Hidden or office network"
        onClicked: { root.leaving(); Quickshell.execDetached(["nm-connection-editor", "--create", "--type=802-11-wireless"]); }
    }
}
