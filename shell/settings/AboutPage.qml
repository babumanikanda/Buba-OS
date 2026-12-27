import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.kit
import "../files/Kinds.js" as Kinds

Page {
    id: page
    property var facts: ({})
    property bool copied: false
    readonly property var disk: (facts.disk ?? "").split(" ").map(Number)
    Process {
        running: true
        command: ["buba-info", "about"]
        stdout: StdioCollector { onStreamFinished: { const f = {}; text.split("\n").forEach(l => { const [k, v] = l.split("\t"); if (v) f[k] = f[k] ? f[k] + "\n" + v : v; }); page.facts = f; } }
    }
    Item {
        width: parent.width; height: 96
        Image { id: logo; x: 6; anchors.verticalCenter: parent.verticalCenter; width: 72; height: 72; sourceSize: Qt.size(144, 144); source: "../assets/apps/buba.svg" }
        Column {
            anchors { left: logo.right; leftMargin: 18; verticalCenter: parent.verticalCenter }
            spacing: 3
            Txt { text: Config.name; font.pixelSize: Theme.hero; strong: true }
            Txt { text: page.facts.live ? "Live system from the USB stick. Nothing is saved after a restart." : page.facts.system ?? ""; color: Theme.dim }
        }
    }
    Group {
        visible: !!page.facts.live
        Line { icon: "hard-drive-download"; title: "Install Buba OS"; sub: "Copies the system to an empty partition you choose"; go: true; onClicked: Quickshell.execDetached([Config.terminal, "--hold", "--title=Install Buba OS", "sudo", "buba-install"]) }
    }
    Group {
        title: "This computer"
        Repeater {
            model: [["laptop", "Model", page.facts.machine], ["cpu", "Processor", page.facts.cpu], ["memory-stick", "Memory", page.facts.memory], ["monitor", "Graphics", page.facts.graphics], ["terminal", "Linux kernel", page.facts.kernel]].filter(r => r[2])
            Line { required property var modelData; icon: modelData[0]; title: modelData[1]; sub: modelData[2] }
        }
        Line {
            visible: page.disk.length === 2 && !page.facts.live
            icon: "hard-drive"; title: "Storage"; sub: Kinds.size(page.disk[1]) + " free of " + Kinds.size(page.disk[0])
            Rectangle { width: 160; height: 8; radius: 4; color: Theme.track; anchors.verticalCenter: parent.verticalCenter; Rectangle { height: 8; radius: 4; color: Theme.accent; width: parent.width * Math.min(1, 1 - page.disk[1] / page.disk[0]) } }
        }
    }
    Group {
        title: "Clock"
        Line { icon: "clock"; title: "24-hour clock"; toggle: true; on: Config.hour24; onToggled: v => Config.hour24 = v }
    }
    Group {
        title: "Help"
        Line { icon: "circle-help"; title: "Welcome"; sub: "The first steps and the most useful keys"; go: true; onClicked: Quickshell.execDetached(["buba", "ipc", "ui", "toggle", "welcome"]) }
        Line {
            icon: "clipboard-list"; title: "Copy a report"; sub: "Hardware and versions, for a bug report. It goes to the clipboard only."
            Btn { text: page.copied ? "Copied" : "Copy"; icon: page.copied ? "check" : "copy"; onClicked: { Quickshell.execDetached(["sh", "-c", "buba doctor | wl-copy"]); page.copied = true; } }
        }
    }
}
