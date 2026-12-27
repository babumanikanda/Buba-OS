import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services

// Pinned and running programs, one icon each. Click opens, focuses, or minimises the window in front; with several windows
// it goes from one to the next. Middle click opens another window, right click has the rest.
Row {
    id: root
    required property var menu       // the bar's Popup
    spacing: 2
    height: parent?.height ?? 0
    Repeater {
        model: ScriptModel { values: Windows.groups; objectProp: "id" }
        Pressable {
            id: app
            required property var modelData
            readonly property var group: Windows.groups.find(g => g.id === modelData.id) ?? modelData
            readonly property var windows: group.windows
            readonly property bool active: windows.some(w => w.activated)
            readonly property bool away: windows.length > 0 && windows.every(w => Windows.minimized(w))
            readonly property string file: Quickshell.iconPath(group.entry?.icon ?? group.id, true)
            width: 34; height: 34; radius: 11
            anchors.verticalCenter: parent?.verticalCenter
            base: active ? Theme.track : "transparent"
            label: group.entry?.name ?? group.id
            tip: windows.length > 1 ? label + ", " + windows.length + " windows" : windows.length ? windows[0].title || label : label
            onClicked: {
                if (!windows.length) { hop.restart(); Windows.start(group.entry); return; }
                const i = windows.findIndex(w => w.activated);
                if (i >= 0 && windows.length === 1) Windows.minimize(windows[0]);
                else Windows.show(windows[(i + 1) % windows.length]);
            }
            area.acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            onMiddleClicked: { hop.restart(); Windows.start(group.entry); }
            onRightClicked: {
                const p = mapToItem(root.menu, 0, -10), cut = t => t.length > 34 ? t.slice(0, 33) + "…" : t;
                root.menu.show(p.x, p.y, windows.slice(0, 8).map(w => ({ icon: Windows.minimized(w) ? "minus" : w.activated ? "check" : "app-window", text: cut(w.title || label), run: () => Windows.show(w) }))
                    .concat(windows.length ? [{ line: true }] : [])
                    .concat((group.entry?.actions ?? []).slice(0, 4).map(a => ({ icon: "zap", text: cut(a.name), run: () => a.execute() })))
                    .concat([
                        { icon: "plus", text: windows.length ? "New window" : "Open", off: !group.entry, run: () => Windows.start(group.entry) },
                        { icon: group.pinned ? "pin-off" : "pin", text: group.pinned ? "Take off the bar" : "Keep in the bar", off: !group.entry, run: () => Windows.pin(group.id, !group.pinned) }])
                    .concat(windows.length ? [
                        { icon: "minus", text: windows.length > 1 ? "Minimise all" : "Minimise", off: away, run: () => windows.filter(w => !Windows.minimized(w)).forEach(w => Windows.minimize(w)) },
                        { icon: "x", text: windows.length > 1 ? "Close all" : "Close", danger: true, run: () => windows.forEach(w => w.close()) }] : []));
            }
            Item {   // jumps once when the program starts, because the window can need a second
                id: pic
                anchors.fill: parent
                opacity: app.away ? .5 : 1
                Behavior on opacity { NumberAnimation { duration: 140 } }
                transform: Translate { id: lift }
                SequentialAnimation { id: hop; loops: Theme.reducedMotion ? 0 : 2
                    NumberAnimation { target: lift; property: "y"; to: -7; duration: 170; easing.type: Easing.OutQuad }
                    NumberAnimation { target: lift; property: "y"; to: 0; duration: 170; easing.type: Easing.InQuad } }
                Image { visible: app.file; anchors.centerIn: parent; width: 22; height: 22; sourceSize: Qt.size(44, 44); source: app.file }
                Icon { visible: !app.file; anchors.centerIn: parent; name: "app-window" }
            }
            Rectangle {
                visible: app.windows.length > 0
                anchors { bottom: parent.bottom; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
                height: 3; radius: 1.5; width: app.active ? 12 : app.windows.length > 1 ? 8 : 4
                color: app.active ? Theme.accent : Theme.faint
                Behavior on width { enabled: !Theme.reducedMotion; NumberAnimation { duration: 140 } }
            }
        }
    }
}
