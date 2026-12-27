import QtQuick
import qs.theme

// A menu that opens at the pointer or below a button, inside its window. entries: [{ icon, text, hint, danger, off, line, run }]
// `line: true` draws a separator. It is put above everything else by its parent.
Item {
    id: root
    property var entries: []
    property bool open: false
    property int at: -1           // row under the keyboard
    property point origin
    property var giveBack: null   // gets the keyboard again after closing
    property bool above: false    // for the bar: the menu grows upwards and is real glass, because Hyprland blurs behind it
    anchors.fill: parent
    visible: box.opacity > 0
    z: 100

    function show(x, y, list, from) {
        entries = list.filter(e => e);
        origin = Qt.point(x, y);
        giveBack = from ?? null;
        at = -1;
        open = true;
        keys.forceActiveFocus();
    }
    function close() { if (!open) return; open = false; giveBack?.forceActiveFocus(); }
    function pick(e) { if (e.off || e.line) return; close(); e.run(); }
    function step(d) {
        for (let i = 0, n = entries.length, k = at; i < n; i++) {
            k = (k + d + n) % n;
            if (!entries[k].line && !entries[k].off) { at = k; return; }
        }
    }

    MouseArea { anchors.fill: parent; enabled: root.open; acceptedButtons: Qt.AllButtons; onPressed: root.close(); onWheel: root.close() }
    Item {
        id: keys
        Keys.onEscapePressed: root.close()
        Keys.onDownPressed: root.step(1)
        Keys.onUpPressed: root.step(-1)
        Keys.onReturnPressed: if (root.at >= 0) root.pick(root.entries[root.at])
        Keys.onPressed: e => e.accepted = true
    }
    Glass {
        id: box
        readonly property bool down: !root.above && (root.origin.y + height + 8 < root.height || root.origin.y < root.height / 2)
        x: Math.max(8, Math.min(root.width - width - 8, root.origin.x))
        y: Math.max(8, Math.min(root.height - height - 8, down ? root.origin.y : root.origin.y - height))
        width: Math.max(200, col.implicitWidth + 12); height: col.implicitHeight + 12
        radius: Theme.rMenu; tintA: root.above ? Theme.tintA : Theme.menu; tintB: root.above ? Theme.tintB : Theme.menu
        opacity: root.open ? 1 : 0
        scale: s.value; transformOrigin: down ? Item.TopLeft : Item.BottomLeft
        Behavior on opacity { NumberAnimation { duration: root.open ? 120 : 80 } }
        Spring { id: s; to: root.open ? 1 : .94; up: "follow"; epsilon: .0005 }
        Column {
            id: col
            x: 6; y: 6
            Repeater {
                model: root.entries
                Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool lit: !modelData.off && (hit.containsMouse || root.at === index)
                    implicitWidth: modelData.line ? 0 : words.implicitWidth + hint.implicitWidth + 74
                    width: box.width - 12; height: modelData.line ? 9 : 34
                    opacity: modelData.off ? .45 : 1
                    Rectangle { visible: !!row.modelData.line; anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.line }
                    Rectangle { visible: !row.modelData.line; anchors.fill: parent; radius: Theme.rButton; color: row.lit ? Theme.track : "transparent" }
                    Icon { visible: !!row.modelData.icon; x: 10; name: row.modelData.icon ?? ""; size: 16; anchors.verticalCenter: parent.verticalCenter; color: row.modelData.danger ? Theme.bad : Theme.text }
                    Txt { id: words; visible: !row.modelData.line; x: 36; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.text ?? ""; color: row.modelData.danger ? Theme.bad : Theme.text }
                    Txt { id: hint; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: row.modelData.hint ?? ""; color: Theme.dim; font.pixelSize: Theme.small }
                    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; enabled: !row.modelData.line; onEntered: root.at = row.index; onClicked: root.pick(row.modelData) }
                    Accessible.role: Accessible.MenuItem
                    Accessible.name: row.modelData.text ?? ""
                }
            }
        }
    }
}
