import QtQuick
import qs.theme

// A question on top of a window. show({ title, text, field, stem, check, buttons: [{ text, on, danger, run }] })
// The first button is the way out: Esc and a click beside the box do the same.
Item {
    id: root
    property var back: null          // gets the keyboard afterwards
    property var q: ({ buttons: [] })
    property bool open: false
    property alias extra: more.data
    property int wide: 380
    readonly property string problem: q.field !== undefined && q.check ? q.check(field.text) : ""
    anchors.fill: parent
    visible: opacity > 0
    opacity: open ? 1 : 0
    z: 90
    Behavior on opacity { NumberAnimation { duration: root.open ? 140 : 80 } }

    function show(what) {
        q = what;
        open = true;
        if (what.field !== undefined) { field.text = what.field; field.input.forceActiveFocus(); field.input.select(0, what.stem ?? what.field.length); }
        else (row.children[Math.max(0, (what.buttons ?? []).findIndex(b => b.on))] ?? keys).forceActiveFocus();
    }
    function close() { open = false; back?.forceActiveFocus(); }
    function press(b) { if (!b) { close(); return; } if (b.on && problem) return; const t = field.text; close(); if (b.run) b.run(t); }

    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, Theme.dark ? .38 : .22); MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onClicked: root.close(); onWheel: {} } }
    FocusScope {
        id: keys
        anchors.centerIn: parent
        width: Math.min(root.wide, root.width - 40); height: col.implicitHeight + 40
        scale: s.value
        Spring { id: s; to: root.open ? 1 : .95; up: "follow"; epsilon: .0005 }
        Keys.onEscapePressed: root.close()
        Glass { anchors.fill: parent; radius: Theme.rSmall; tintA: Theme.menu; tintB: Theme.menu; MouseArea { anchors.fill: parent } }
        Column {
            id: col
            x: 20; y: 20; width: parent.width - 40; spacing: 12
            Txt { width: parent.width; text: root.q.title ?? ""; strong: true; font.pixelSize: 16; wrapMode: Text.Wrap }
            Txt { visible: text; width: parent.width; text: root.q.text ?? ""; color: Theme.dim; wrapMode: Text.Wrap }
            Field { id: field; visible: root.q.field !== undefined; width: parent.width; onAccepted: root.press(root.q.buttons.find(b => b.on)) }
            Txt { visible: text; width: parent.width; text: root.problem; color: Theme.bad; font.pixelSize: Theme.small; wrapMode: Text.Wrap }
            Column { id: more; width: parent.width; visible: children.length > 0 }
            Row {
                id: row
                anchors.right: parent.right; spacing: 8
                Repeater { model: root.q.buttons ?? []; Btn { required property var modelData; text: modelData.text; on: !!modelData.on; danger: !!modelData.danger; enabled: !(modelData.on && root.problem); onClicked: root.press(modelData) } }
            }
        }
    }
}
