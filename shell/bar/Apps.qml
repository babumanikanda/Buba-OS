import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.kit

// Running apps, one icon per app. Click focuses, click again cycles its windows, middle click closes.
Row {
    id: root
    spacing: 2
    height: parent.height
    readonly property var groups: {
        const out = [];
        for (const t of ToplevelManager.toplevels.values) {
            const g = out.find(x => x.id === t.appId);
            if (g) g.windows.push(t); else out.push({ id: t.appId, windows: [t] });
        }
        return out;
    }
    Repeater {
        model: ScriptModel { values: root.groups; objectProp: "id" }
        Pressable {
            id: app
            required property var modelData
            readonly property var windows: modelData.windows
            readonly property bool active: windows.some(w => w.activated)
            readonly property var entry: DesktopEntries.heuristicLookup(modelData.id)
            readonly property string file: Quickshell.iconPath(entry?.icon ?? modelData.id, true)
            width: 34; height: 34; radius: 11
            anchors.verticalCenter: parent.verticalCenter
            base: active ? Theme.track : "transparent"
            label: entry?.name ?? modelData.id
            onClicked: {
                const i = windows.findIndex(w => w.activated);
                windows[(i + 1) % windows.length].activate();
            }
            area.acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            area.onPressed: e => { if (e.button === Qt.MiddleButton) windows.find(w => w.activated)?.close() ?? windows[0].close(); }
            Image { visible: app.file; anchors.centerIn: parent; width: 22; height: 22; sourceSize: Qt.size(44, 44); source: app.file }
            Icon { visible: !app.file; anchors.centerIn: parent; name: "app-window" }
            Rectangle {
                anchors { bottom: parent.bottom; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
                height: 3; radius: 1.5; width: app.windows.length > 1 ? 10 : 4
                color: app.active ? Theme.accent : Theme.faint
            }
        }
    }
}
