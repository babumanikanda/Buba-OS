import QtQuick
import qs.theme
import qs.kit

// Keyboard list with a selection that glides. Rows: { icon, file, title, sub }.
ListView {
    id: root
    signal chosen(var row)
    signal removed(var row)
    property bool removable: false

    // Rows that appear under a resting mouse must not steal the selection from the keyboard.
    property point pointer: Qt.point(-1, -1)
    function movedTo(p) {
        const moved = pointer.x >= 0 && Math.abs(p.x - pointer.x) + Math.abs(p.y - pointer.y) > 2;
        if (moved || pointer.x < 0) pointer = p;
        return moved;
    }
    clip: true
    currentIndex: 0
    highlightFollowsCurrentItem: false
    highlight: Rectangle {
        width: root.width; height: 46; radius: Theme.rButton; color: Theme.track; y: at.value
        Spring { id: at; to: root.currentIndex * 46; up: "follow"; down: "follow" }
    }
    delegate: MouseArea {
        id: row
        required property var modelData
        required property int index
        readonly property bool current: ListView.isCurrentItem
        width: root.width; height: 46
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: e => { if (root.movedTo(mapToItem(root, e.x, e.y))) root.currentIndex = index; }
        onClicked: root.chosen(modelData)
        Accessible.role: Accessible.ListItem
        Accessible.name: modelData.title
        Rectangle {
            id: box
            x: 7; width: 32; height: 32; radius: 9; anchors.verticalCenter: parent.verticalCenter
            color: row.modelData.file ? "transparent" : Theme.track
            Image { visible: !!row.modelData.file; anchors.centerIn: parent; width: 26; height: 26; sourceSize: Qt.size(52, 52); source: row.modelData.file ?? ""; asynchronous: true }
            Icon { visible: !row.modelData.file; anchors.centerIn: parent; size: 16; name: row.modelData.icon ?? "app-window" }
        }
        Txt { id: title; anchors { left: box.right; leftMargin: 12; verticalCenter: parent.verticalCenter } text: row.modelData.title; strong: true; width: Math.min(implicitWidth, root.width - 130) }
        Txt { anchors { left: title.right; leftMargin: 10; right: parent.right; rightMargin: 44; verticalCenter: parent.verticalCenter } text: row.modelData.sub ?? ""; color: Theme.dim; font.pixelSize: Theme.small; elide: Text.ElideMiddle }
        Btn { visible: root.removable && row.current; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } implicitHeight: 30; implicitWidth: 30; quiet: true; icon: "x"; iconSize: 14; label: "Remove"; onClicked: root.removed(row.modelData) }
    }
    function move(d) { if (count) { currentIndex = (currentIndex + d + count) % count; positionViewAtIndex(currentIndex, ListView.Contain); } }
    function choose() { if (count) chosen(model[currentIndex]); }
}
