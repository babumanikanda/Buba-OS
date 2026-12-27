import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services

// Opens by itself on the first start, later from Settings, About.
Item {
    id: root
    implicitWidth: 600; implicitHeight: col.implicitHeight
    readonly property bool live: DesktopEntries.byId("buba-install") !== null
    function go(cmd) { Ui.close(); Quickshell.execDetached(cmd); }
    Component.onCompleted: { Prefs.welcomed = true; start.forceActiveFocus(); }
    Column {
        id: col
        width: parent.width; spacing: 14
        Row {
            spacing: 16
            Image { width: 60; height: 60; sourceSize: Qt.size(120, 120); source: "../assets/apps/buba.svg" }
            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 3
                Txt { text: "Welcome to " + Config.name; font.pixelSize: Theme.title; strong: true }
                Txt { text: root.live ? "This is the live system. Try everything, your disks stay as they are." : "Your desktop is ready. Here is what you need on the first day."; color: Theme.dim }
            }
        }
        Grid {
            columns: 2; spacing: 8
            component Step: Tile { width: 296; height: 58 }
            Step { icon: Net.icon; title: "Connect to Wi-Fi"; status: Net.active ? Net.active.name : Net.wired ? "You are online by cable" : Net.status; on: !!Net.active || !!Net.wired; onClicked: root.go(["buba", "settings", "network"]) }
            Step { icon: "palette"; title: "Make it yours"; status: "Theme, wallpaper, window style"; onClicked: root.go(["buba", "settings", "look"]) }
            Step { icon: "folder"; title: "Files"; status: "Documents, pictures, USB sticks"; onClicked: root.go(["buba", "files"]) }
            Step { visible: root.live; icon: "hard-drive-download"; title: "Install " + Config.name; status: "Next to Windows, on an empty partition"; onClicked: { Ui.close(); DesktopEntries.byId("buba-install").execute(); } }
            Step { visible: !root.live; icon: "globe"; title: "Browser"; status: "Firefox"; onClicked: root.go(["buba", "browser"]) }
        }
        Card {
            width: parent.width; height: keys.implicitHeight + 20
            Grid {
                id: keys
                x: 14; y: 10; columns: 2; columnSpacing: 16; rowSpacing: 4
                Repeater {
                    model: [["Super", "Open apps, search files"], ["Super Q", "Close a window"], ["Super E", "Files"], ["Super M", "Maximise, and back"], ["Super A", "Quick settings"], ["Super N", "Minimise"]]
                    Item {
                        required property var modelData
                        width: 276; height: 30
                        Row { anchors.verticalCenter: parent.verticalCenter; spacing: 4; Repeater { model: modelData[0].split(" "); KeyCap { required property string modelData; text: modelData } } }
                        Txt { x: 100; height: parent.height; text: modelData[1]; color: Theme.dim }
                    }
                }
            }
        }
        Item {
            width: parent.width; height: 34
            Txt { height: 34; text: "Super is the key with the Windows sign."; color: Theme.dim; font.pixelSize: Theme.small }
            Row {
                anchors.right: parent.right; spacing: 8
                Btn { quiet: true; text: "All shortcuts"; onClicked: root.go(["buba", "settings", "keys"]) }
                Btn { id: start; text: "Start"; on: true; onClicked: Ui.close() }
            }
        }
    }
}
