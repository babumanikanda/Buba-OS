pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

Singleton {
    id: root
    readonly property var items: data.items
    function add(t) { t = t.trim(); if (t) data.items = data.items.concat([{ text: t, done: false }]); }
    function toggle(i) { data.items = data.items.map((x, j) => j === i ? { text: x.text, done: !x.done } : x); }
    function remove(i) { data.items = data.items.filter((x, j) => j !== i); }
    FileView {
        path: Config.dataDir + "/todo.json"
        blockLoading: true; printErrors: false
        property bool ready: false             // as in Prefs.qml: never write before the file was read
        Component.onCompleted: { waitForJob(); ready = true; }
        onAdapterUpdated: if (ready) writeAdapter()
        JsonAdapter { id: data; property var items: [] }
    }
}
