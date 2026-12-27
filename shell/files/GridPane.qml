import QtQuick
import Quickshell
import qs.theme
import qs.kit

GridView {
    id: root
    required property var win
    readonly property int columns: Math.max(1, Math.floor(width / cellWidth))
    function reveal(i) { if (i >= 0) positionViewAtIndex(i, GridView.Contain); }
    anchors { fill: parent; leftMargin: 12; rightMargin: 4 }
    cellWidth: Math.floor((width - 8) / Math.max(1, Math.floor((width - 8) / 116))); cellHeight: 122
    topMargin: 2; bottomMargin: 10
    clip: true; focus: true; keyNavigationEnabled: false
    boundsBehavior: Flickable.StopAtBounds
    interactive: false                       // a drag in the empty space draws a frame, the wheel scrolls
    model: ScriptModel { values: root.win.ordered; objectProp: "key" }
    delegate: Entry {
        win: root.win
        width: root.cellWidth - 6; height: root.cellHeight - 6
        FileIcon { id: pic; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 8 } size: 62; file: parent.modelData; badge: parent.modelData.dir ? Places.icon(parent.modelData.path) : ""; opacity: parent.faded ? .45 : 1 }
        Txt {
            anchors { top: pic.bottom; topMargin: 5; left: parent.left; right: parent.right; margins: 5 }
            text: parent.modelData.name; font.pixelSize: Theme.small; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignTop
            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: parent.modelData.name[0] === "." ? Theme.dim : Theme.text
        }
    }
    Frame { win: root.win; view: root; hits: (a, b) => {
        const out = [], n = root.win.ordered.length;
        for (let i = 0; i < n; i++) { const x = i % root.columns * root.cellWidth, y = Math.floor(i / root.columns) * root.cellHeight; if (x < b.x && x + root.cellWidth - 6 > a.x && y < b.y && y + root.cellHeight - 6 > a.y) out.push(root.win.ordered[i].path); }
        return out;
    } }
    ScrollMark { view: root }
}
