import QtQuick
import Quickshell.Io
import qs.theme
import qs.kit
import qs.services
import "Kinds.js" as Kinds

// Properties of one or more files.
Ask {
    id: root
    property var files: []
    property var facts: ({})
    readonly property var one: files.length === 1 ? files[0] : null
    function open_(list) { files = list; facts = {}; asker.exec(["buba-fs", "info"].concat(list.map(f => f.path))); }
    function show(list) { open_(list); q = { title: one ? one.name : list.length + " items", buttons: [{ text: "Close", on: true }] }; open = true; forceActiveFocus(); }
    Keys.onEscapePressed: close()
    Keys.onReturnPressed: close()
    Process { id: asker; stdout: StdioCollector { onStreamFinished: { const f = {}; text.split("\n").forEach(l => { const i = l.indexOf("\t"); if (i > 0) f[l.slice(0, i)] = l.slice(i + 1); }); root.facts = f; } } }
    extra: [
        FileIcon { visible: !!root.one; anchors.horizontalCenter: parent.horizontalCenter; size: 84; file: root.one },
        Item { width: 1; height: 10 },
        Repeater {
            model: [
                ["Kind", root.one ? Kinds.kind(root.one.name, root.one.dir) + (root.facts.type && !root.one.dir ? "  (" + root.facts.type + ")" : "") : ""],
                ["Size", root.facts.size ? Kinds.size(Number(root.facts.size)) + ((root.one?.dir || !root.one) && root.facts.count ? ", " + (Number(root.facts.count) - (root.one ? 1 : 0)) + " items" : "") : "Counting…"],
                ["Folder", root.files.length ? Kinds.parent(root.files[0].path).replace(Config.home, "Home") : ""],
                ["Changed", root.facts.time ? Kinds.when(Number(root.facts.time) * 1000, Clock.now.getTime()) : ""],
                ["Points to", root.facts.link ?? ""],
                ["Owner", root.facts.owner ? root.facts.owner + "  " + root.facts.mode : ""]
            ].filter(r => r[1])
            Row {
                required property var modelData
                width: parent?.width ?? 0; height: Math.max(26, value.implicitHeight + 8)
                Txt { width: 84; height: parent.height; text: modelData[0]; color: Theme.dim }
                Txt { id: value; width: parent.width - 84; height: parent.height; text: modelData[1]; wrapMode: Text.WrapAnywhere; maximumLineCount: 3 }
            }
        }
    ]
}
