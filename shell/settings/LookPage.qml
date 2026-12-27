import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.kit

Page {
    id: page
    property var own: []       // pictures of the user
    readonly property int across: Math.max(2, Math.floor((width - 12) / 150))
    Process { running: true; command: ["buba-info", "pictures"]; stdout: StdioCollector { onStreamFinished: page.own = text.split("\n").filter(l => l) } }

    Group {
        title: "Theme"
        Item {
            width: parent.width; height: 128
            Row {
                anchors.centerIn: parent; spacing: 12
                Repeater {
                    model: [{ dark: false, text: "Light" }, { dark: true, text: "Dark" }]
                    Pressable {   // a small desktop in that theme
                        id: mode
                        required property var modelData
                        readonly property bool now: Prefs.dark === modelData.dark
                        width: Math.min(220, (page.width - 48) / 2); height: 112; radius: 14; label: modelData.text + " theme"
                        onClicked: Prefs.dark = modelData.dark
                        Image { anchors { fill: parent; margins: 4 } source: "file://" + Theme.wallpaper; sourceSize: Qt.size(440, 0); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Rectangle { x: 18; y: 16; width: parent.width * .5; height: 58; radius: 8; color: mode.modelData.dark ? "#f01c1a22" : "#f4fbfafd"
                            Repeater { model: 3; Rectangle { required property int index; x: 10; y: 12 + index * 13; height: 5; radius: 2.5; width: [60, 44, 52][index]; color: index === 0 ? Theme.accent : mode.modelData.dark ? "#66ffffff" : "#55000000" } } }
                        Rectangle { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 11 } width: 84; height: 20; radius: 10; color: mode.modelData.dark ? "#e01c1a22" : "#f0fbfafd"; Txt { anchors.centerIn: parent; text: mode.modelData.text; font.pixelSize: 11; strong: true; color: mode.modelData.dark ? "#f6f6f8" : "#16161a" } }
                        Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border { width: mode.now ? 3 : 0; color: Theme.accent } }
                    }
                }
            }
        }
    }
    Group {
        title: "Wallpaper"
        note: "The accent colour comes from the picture. Your own pictures are found in the Pictures folder."
        Grid {
            x: 6; columns: page.across; spacing: 6; topPadding: 6; bottomPadding: 6
            Repeater {
                model: ["dusk", "sea", "dawn"].concat(page.own)
                Pressable {
                    id: wall
                    required property string modelData
                    readonly property string file: Config.picture(modelData)
                    readonly property bool now: Theme.wallpaper === file
                    width: Math.floor((page.width - 24 - (page.across - 1) * 6) / page.across); height: Math.round(width * .6); radius: 12
                    label: modelData.split("/").pop() + " as wallpaper"
                    onClicked: Prefs.wallpaper = modelData
                    Rectangle { anchors { fill: parent; margins: 4 } radius: 9; color: Theme.track; clip: true; Image { id: pic; anchors.fill: parent; source: "file://" + wall.file; sourceSize: Qt.size(300, 0); fillMode: Image.PreserveAspectCrop; asynchronous: true } }
                    Rectangle { anchors.fill: parent; radius: 12; color: "transparent"; border { width: wall.now ? 3 : 0; color: Theme.accent } }
                }
            }
        }
        Line { icon: "folder-open"; title: "Open the Pictures folder"; go: true; onClicked: Quickshell.execDetached(["sh", "-c", 'buba files "$(xdg-user-dir PICTURES)"']) }
    }
    Group {
        title: "Effects"
        Line { icon: "droplets"; title: "Glass"; sub: "Blur behind the bar and panels. Light saves battery."; Segmented { width: 210; value: Prefs.blur; options: [{ value: "full", text: "Full" }, { value: "light", text: "Light" }, { value: "off", text: "Off" }]; onPicked: v => Prefs.blur = v } }
        Line { icon: "sparkles"; title: "Motion"; sub: "Calm does not bounce, Reduced does not move."; Segmented { width: 240; value: Prefs.motion; options: [{ value: "full", text: "Full" }, { value: "calm", text: "Calm" }, { value: "reduced", text: "Reduced" }]; onPicked: v => Prefs.motion = v } }
    }
}
