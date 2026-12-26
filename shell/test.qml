import QtQuick
import Quickshell
import qs.theme
import qs.kit

// Kit test page: qs -p shell/test.qml. Left dark, right light is one theme at a time; F2 switches.
ShellRoot {
    FloatingWindow {
        implicitWidth: 1100; implicitHeight: 640
        Image { anchors.fill: parent; source: "file://" + Theme.wallpaper; fillMode: Image.PreserveAspectCrop }
        Column {
            anchors.centerIn: parent; spacing: 24
            Glass {
                width: 640; height: 420; radius: Theme.rMain
                Column {
                    anchors { fill: parent; margins: Theme.pad }
                    spacing: 12
                    Txt { text: Config.name + " kit"; font.pixelSize: Theme.title; strong: true }
                    Txt { text: "வணக்கம், இன்று எப்படி இருக்கிறீர்கள்? 0123456789"; }
                    Txt { text: "Secondary text in dim"; color: Theme.dim; font.pixelSize: Theme.small }
                    Row { spacing: 8
                        Btn { text: "Primary"; on: true; onClicked: Prefs.dark = !Prefs.dark }
                        Btn { text: "Normal"; icon: "settings-2" }
                        Btn { text: "Quiet"; quiet: true }
                        Btn { text: "Delete"; danger: true; icon: "trash-2" }
                        Btn { icon: "bell"; label: "Bell" }
                        Btn { text: "Off"; enabled: false }
                    }
                    Row { spacing: 8
                        Tile { width: 196; icon: "wifi"; title: "Wi-Fi"; status: "Home 5G"; on: true; more: true }
                        Tile { width: 196; icon: "bluetooth"; title: "Bluetooth"; status: "Off"; more: true }
                        Tile { width: 196; icon: "moon"; title: "Dark"; status: "On"; on: true }
                    }
                    FatSlider { id: vol; width: 604; value: .6; icon: "volume-2"; label: "Volume"; onMoved: v => value = v }
                    Segmented { width: 604; value: "b"; options: [{ value: "a", text: "Saver", icon: "leaf" }, { value: "b", text: "Balanced", icon: "gauge" }, { value: "c", text: "Fast", icon: "zap" }]; onPicked: v => value = v }
                    Field { width: 604; icon: "search"; placeholder: "Search" }
                }
            }
            Row { spacing: 8; anchors.horizontalCenter: parent.horizontalCenter
                Island { Txt { text: "Island"; height: parent.height } Meter { value: .4; anchors.verticalCenter: parent.verticalCenter } Meter { value: .95; anchors.verticalCenter: parent.verticalCenter } }
                Island { height: Theme.pill; Icon { name: "music"; anchors.verticalCenter: parent.verticalCenter } Txt { text: "Pill"; strong: true; height: parent.height } }
            }
        }
    }
}
