//@ pragma AppId buba.files
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.files

// The Files app: `buba files [FOLDER]`. One process holds all its windows and ends after the last one is closed.
ShellRoot {
    id: root
    property var windows: []
    property int next: 0
    function open(path) { windows = windows.concat([{ id: next++, path: path || Config.home }]); }
    function close(id) { windows = windows.filter(w => w.id !== id); leave(); }
    function leave() { if (!windows.length && !Jobs.busy) Qt.quit(); }     // a running copy is finished first
    Component.onCompleted: open(Quickshell.env("BUBA_OPEN"))
    Connections { target: Jobs; function onFinished() { root.leave(); } }
    IpcHandler { target: "files"; function open(path: string): void { root.open(path); } }
    Variants {
        model: root.windows
        FilesWindow {
            required property var modelData
            start: modelData.path
            onClosed: root.close(modelData.id)
            onAnother: p => root.open(p)
        }
    }
}
