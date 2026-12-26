import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.theme
import qs.kit
import qs.services

Item {
    id: root
    property string page: "main"    // main | wifi | bluetooth | sound | look
    implicitWidth: 348
    implicitHeight: stack.item?.implicitHeight ?? 300
    Component.onCompleted: Brightness.refresh()
    Loader { id: stack; width: parent.width; focus: true; sourceComponent: ({ main: mainC, wifi: wifiC, bluetooth: blueC, sound: soundC, look: lookC })[root.page]; onLoaded: item.forceActiveFocus() }   // so Tab goes on inside the new page

    component Head: Row {
        property string title
        spacing: 6
        Btn { quiet: true; icon: "chevron-left"; label: "Back"; onClicked: root.page = "main" }
        Txt { text: parent.title; font.pixelSize: Theme.title; strong: true; height: 34 }
    }
    component Section: Txt { color: Theme.dim; font.pixelSize: Theme.small }

    Component {
        id: mainC
        Column {
            spacing: 10
            Grid {
                columns: 2; spacing: 8
                readonly property real cell: 170
                Tile { width: 170; icon: Net.wifiIcon; title: "Wi-Fi"; status: Net.status; on: Net.wifiOn && !!Net.wifi; more: true; onClicked: Net.toggle(); onDetails: root.page = "wifi" }
                Tile { width: 170; icon: Blue.icon; title: "Bluetooth"; status: Blue.status; on: Blue.on; more: true; onClicked: Blue.toggle(); onDetails: root.page = "bluetooth" }
                Tile { width: 170; icon: Prefs.dark ? "moon" : "sun"; title: "Dark mode"; status: Prefs.dark ? "On" : "Off"; on: Prefs.dark; more: true; onClicked: Prefs.dark = !Prefs.dark; onDetails: root.page = "look" }
                Tile { width: 170; icon: "sunset"; title: "Night light"; status: Night.on ? Config.nightTemperature + " K" : "Off"; on: Night.on; onClicked: Night.on = !Night.on }
            }
            Row {
                spacing: 8
                FatSlider { width: 306; label: "Volume"; icon: Audio.icon; value: Audio.volume; dimmed: Audio.muted; onMoved: v => Audio.set(v); onIconClicked: Audio.toggleMute() }
                Btn { y: 2; quiet: true; icon: "chevron-right"; label: "Sound outputs"; onClicked: root.page = "sound" }
            }
            FatSlider { visible: Brightness.available; width: 348; label: "Brightness"; icon: "sun"; value: Brightness.value; onMoved: v => Brightness.set(v) }
            Segmented {
                width: 348
                value: Power.profile
                options: [{ value: PowerProfile.PowerSaver, text: "Saver", icon: "leaf" }, { value: PowerProfile.Balanced, text: "Balanced", icon: "gauge" }]
                    .concat(Power.fast ? [{ value: PowerProfile.Performance, text: "Fast", icon: "zap" }] : [])
                onPicked: v => Power.setProfile(v)
            }
            Item {
                width: 348; height: 34
                Txt { visible: Power.present; anchors.verticalCenter: parent.verticalCenter; text: Math.round(Power.level * 100) + "%, " + Power.remaining; color: Theme.dim; font.pixelSize: Theme.small }
                Row {
                    anchors.right: parent.right; spacing: 6
                    Btn { icon: "camera"; label: "Screenshot"; onClicked: { Ui.close(); Quickshell.execDetached(["buba", "shot", "area"]); } }
                    Btn { icon: "lock"; label: "Lock"; onClicked: { Ui.close(); Quickshell.execDetached(["loginctl", "lock-session"]); } }
                    Btn { icon: "power"; label: "Power menu"; onClicked: Ui.panel = "power" }
                }
            }
        }
    }

    Component {
        id: wifiC
        Column {
            id: wifi
            property var asking: null
            property string error: ""
            spacing: 8
            Component.onCompleted: Net.scan(true)
            Component.onDestruction: Net.scan(false)
            Item {
                width: 348; height: 34
                Head { title: "Wi-Fi" }
                Btn { anchors.right: parent.right; text: Net.wifiOn ? "On" : "Off"; on: Net.wifiOn; onClicked: Net.toggle() }
            }
            Txt { visible: wifi.error; width: 348; text: wifi.error; color: Theme.bad; font.pixelSize: Theme.small; wrapMode: Text.Wrap }
            Txt { visible: Net.networks.length === 0; width: 348; height: 60; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; text: !Net.wifi ? "No Wi-Fi adapter found" : Net.wifiOn ? "Looking for networks" : "Wi-Fi is off" }
            ListView {
                width: 348; height: Math.min(300, contentHeight); clip: true
                model: ScriptModel { values: Net.networks }
                delegate: Pressable {
                    id: net
                    required property var modelData
                    readonly property bool asked: wifi.asking === modelData
                    width: 348; height: asked ? 92 : 44
                    ring: !asked
                    label: modelData.name
                    onClicked: {
                        wifi.error = "";
                        if (modelData.connected) modelData.disconnect();
                        else if (modelData.known || Net.isOpen(modelData)) modelData.connect();
                        else if (Net.takesPassword(modelData)) wifi.asking = asked ? null : modelData;
                        else wifi.error = "This network needs more than a password. Use the button below.";
                    }
                    Connections {
                        target: net.modelData
                        // NetworkManager keeps a wrong password as saved, so ask again instead of retrying it for ever.
                        function onConnectionFailed(reason) {
                            const lost = Net.outOfRange(reason);
                            wifi.error = lost ? net.modelData.name + " is out of range." : "Could not connect to " + net.modelData.name + ". Check the password.";
                            if (!lost && Net.takesPassword(net.modelData)) wifi.asking = net.modelData;
                        }
                    }
                    Icon { x: 10; y: 13; name: Net.strengthIcon(net.modelData.signalStrength); color: net.modelData.connected ? Theme.accent : Theme.text }
                    Txt { x: 40; width: 200; height: 44; text: net.modelData.name; strong: net.modelData.connected }
                    Txt { anchors { right: parent.right; rightMargin: 10 } height: 44; color: Theme.dim; font.pixelSize: Theme.small
                          text: net.modelData.stateChanging ? "Connecting" : net.modelData.connected ? "Connected" : net.modelData.known ? "Saved" : "" }
                    Loader {
                        active: net.asked; x: 8; y: 46; width: 332
                        sourceComponent: Field {
                            icon: "lock"; placeholder: "Password"; secret: true
                            Component.onCompleted: input.forceActiveFocus()
                            onAccepted: {
                                wifi.error = Net.passwordProblem(net.modelData, text);
                                if (wifi.error) return;
                                net.modelData.connectWithPsk(text);
                                wifi.asking = null;
                            }
                        }
                    }
                }
            }
            Btn {
                visible: !!Net.wifi && Net.wifiOn
                quiet: true; icon: "plus"; font_: Theme.small
                text: "Hidden or office network"
                onClicked: { Ui.close(); Quickshell.execDetached(["nm-connection-editor", "--create", "--type=802-11-wireless"]); }
            }
        }
    }

    Component {
        id: blueC
        Column {
            spacing: 8
            readonly property bool powered: Blue.on
            onPoweredChanged: Blue.scan(true)     // also when it is switched on from this page
            Component.onCompleted: { Blue.error = ""; Blue.scan(true); }
            Component.onDestruction: Blue.scan(false)
            Item {
                width: 348; height: 34
                Head { title: "Bluetooth" }
                Btn { anchors.right: parent.right; visible: !!Blue.adapter; text: Blue.on ? "On" : "Off"; on: Blue.on; onClicked: Blue.toggle() }
            }
            Txt { visible: Blue.error; width: 348; text: Blue.error; color: Theme.bad; font.pixelSize: Theme.small; wrapMode: Text.Wrap }
            Txt { visible: Blue.devices.length === 0; width: 348; height: 60; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; text: !Blue.adapter ? "No Bluetooth adapter found" : Blue.on ? "Looking for devices" : "Bluetooth is off" }
            ListView {
                width: 348; height: Math.min(300, contentHeight); clip: true
                model: ScriptModel { values: Blue.devices }
                delegate: Pressable {
                    id: dev
                    required property var modelData
                    width: 348; height: 44; label: modelData.name
                    onClicked: Blue.choose(modelData)
                    Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; name: dev.modelData.connected ? "bluetooth-connected" : "bluetooth"; color: dev.modelData.connected ? Theme.accent : Theme.text }
                    Txt { x: 40; width: 190; height: 44; text: dev.modelData.name; strong: dev.modelData.connected }
                    Txt { anchors { right: parent.right; rightMargin: 10 } height: 44; color: Theme.dim; font.pixelSize: Theme.small
                          text: dev.modelData.pairing ? "Pairing" : dev.modelData.connected ? (dev.modelData.batteryAvailable ? Math.round(dev.modelData.battery * 100) + "%" : "Connected") : dev.modelData.paired ? "Paired" : "New" }
                }
            }
        }
    }

    Component {
        id: soundC
        Column {
            spacing: 8
            Head { title: "Sound output" }
            Txt { visible: Audio.sinks.length === 0; width: 348; height: 60; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; text: "No sound output found" }
            Repeater {
                model: ScriptModel { values: Audio.sinks }
                Pressable {
                    id: out
                    required property var modelData
                    readonly property bool current: modelData === Audio.sink
                    width: 348; height: 44; label: Audio.label(modelData)
                    onClicked: Audio.use(modelData)
                    Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "volume-2"; color: out.current ? Theme.accent : Theme.text }
                    Txt { x: 40; width: 264; height: 44; text: Audio.label(out.modelData); strong: out.current }
                    Icon { visible: out.current; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } name: "check"; color: Theme.accent }
                }
            }
        }
    }

    Component {
        id: lookC
        Column {
            spacing: 8
            Head { title: "Look and motion" }
            Segmented { width: 348; value: Prefs.dark; options: [{ value: false, text: "Light", icon: "sun" }, { value: true, text: "Dark", icon: "moon" }]; onPicked: v => Prefs.dark = v }
            Section { text: "Blur. Light saves battery." }
            Segmented { width: 348; value: Prefs.blur; options: [{ value: "full", text: "Full" }, { value: "light", text: "Light" }, { value: "off", text: "Off" }]; onPicked: v => Prefs.blur = v }
            Section { text: "Motion" }
            Segmented { width: 348; value: Prefs.motion; options: [{ value: "full", text: "Full" }, { value: "calm", text: "Calm" }, { value: "reduced", text: "Reduced" }]; onPicked: v => Prefs.motion = v }
            Section { text: "Wallpaper" }
            Row {
                spacing: 8
                Repeater {
                    model: ["dusk", "sea", "dawn"]
                    Pressable {
                        id: wall
                        required property string modelData
                        readonly property string file: Config.shellDir + "/../wallpapers/" + modelData + ".png"
                        readonly property bool current: Theme.wallpaper === file
                        width: 110; height: 66; label: modelData + " wallpaper"
                        onClicked: Prefs.wallpaper = file
                        Image { anchors { fill: parent; margins: 3 } source: "file://" + wall.file; sourceSize: Qt.size(220, 124); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border { width: wall.current ? 3 : 0; color: Theme.accent } }
                    }
                }
            }
        }
    }
}
