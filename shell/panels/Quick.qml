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
                Tile { width: 170; icon: "sunset"; title: "Night light"; status: Night.on ? "On" : Prefs.night === "evening" ? "From 7 pm" : "Off"; on: Night.on; onClicked: Night.toggle() }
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
                    Btn { icon: "settings-2"; label: "Settings"; onClicked: { Ui.close(); Quickshell.execDetached(["buba", "settings"]); } }
                    Btn { icon: "lock"; label: "Lock"; onClicked: { Ui.close(); Quickshell.execDetached(["loginctl", "lock-session"]); } }
                    Btn { icon: "power"; label: "Power menu"; onClicked: Ui.panel = "power" }
                }
            }
        }
    }

    Component {
        id: wifiC
        Column {
            spacing: 8
            Item {
                width: 348; height: 34
                Head { title: "Wi-Fi" }
                Btn { anchors.right: parent.right; text: Net.wifiOn ? "On" : "Off"; on: Net.wifiOn; onClicked: Net.toggle() }
            }
            WifiList { width: 348; onLeaving: Ui.close() }
        }
    }

    Component {
        id: blueC
        Column {
            spacing: 8
            Item {
                width: 348; height: 34
                Head { title: "Bluetooth" }
                Btn { anchors.right: parent.right; visible: !!Blue.adapter; text: Blue.on ? "On" : "Off"; on: Blue.on; onClicked: Blue.toggle() }
            }
            BlueList { width: 348 }
        }
    }

    Component {
        id: soundC
        Column {
            spacing: 8
            Head { title: "Sound output" }
            SoundList { width: 348 }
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
                        readonly property string file: Config.picture(modelData)
                        readonly property bool current: Theme.wallpaper === file
                        width: 110; height: 66; label: modelData + " wallpaper"
                        onClicked: Prefs.wallpaper = modelData
                        Image { anchors { fill: parent; margins: 3 } source: "file://" + wall.file; sourceSize: Qt.size(220, 124); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border { width: wall.current ? 3 : 0; color: Theme.accent } }
                    }
                }
            }
        }
    }
}
