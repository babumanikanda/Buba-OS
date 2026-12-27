import QtQuick
import Quickshell.Io
import qs.theme
import qs.kit

Page {
    id: page
    property var layouts: []           // [{ code, name }]
    readonly property var chosen: Config.keyboard.split(",").filter(c => c)
    readonly property var found: { const q = find.text.trim().toLowerCase(); return q ? layouts.filter(l => (l.name + " " + l.code).toLowerCase().includes(q) && !chosen.includes(l.code)).slice(0, 8) : []; }
    function name(code) { return layouts.find(l => l.code === code)?.name ?? code; }
    function put(list) { Config.keyboard = list.join(","); }
    Process { running: true; command: ["buba-info", "layouts"]; stdout: StdioCollector { onStreamFinished: page.layouts = text.split("\n").filter(l => l).map(l => ({ code: l.split("\t")[0], name: l.split("\t")[1] })) } }

    Group {
        title: "Keyboard layouts"
        note: page.chosen.length > 1 ? "Alt+Shift goes to the next layout." : "With a second layout you can switch with Alt+Shift."
        Repeater {
            model: page.chosen
            Line {
                required property string modelData
                required property int index
                icon: "keyboard"; title: page.name(modelData); sub: index === 0 && page.chosen.length > 1 ? "Used first" : ""
                Btn { visible: index > 0; quiet: true; icon: "arrow-up"; label: "Use first"; onClicked: page.put([modelData].concat(page.chosen.filter(c => c !== modelData))) }
                Btn { visible: page.chosen.length > 1; quiet: true; icon: "x"; label: "Remove"; onClicked: page.put(page.chosen.filter(c => c !== modelData)) }
            }
        }
        Item { width: parent.width; height: 50; Field { id: find; anchors { fill: parent; margins: 6 } icon: "plus"; placeholder: "Add a layout: English, India, German…"; onAccepted: if (page.found.length) { page.put(page.chosen.concat([page.found[0].code])); text = ""; } } }
        Repeater {
            model: page.found
            Line { required property var modelData; icon: "plus"; title: modelData.name; sub: modelData.code; go: true; onClicked: { page.put(page.chosen.concat([modelData.code]).slice(0, 4)); find.text = ""; } }
        }
    }
    Group {
        title: "Touchpad"
        Line { icon: "mouse"; title: "Tap to click"; sub: "A light tap counts as a press"; toggle: true; on: Config.tapToClick; onToggled: v => Config.tapToClick = v }
        Line { icon: "arrow-up-down"; title: "Natural scrolling"; sub: "The page follows your fingers, as on a phone"; toggle: true; on: Config.naturalScroll; onToggled: v => Config.naturalScroll = v }
    }
}
