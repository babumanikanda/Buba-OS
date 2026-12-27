import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services
import "Kinds.js" as Kinds

Item {
    id: pane
    required property var win
    readonly property int columns: 1
    readonly property bool wide: width > 560
    readonly property bool third: win.inBin || win.searching       // these show where each file is
    function reveal(i) { if (i >= 0) list.positionViewAtIndex(i, ListView.Contain); }
    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }

    component Title: Pressable {
        property string text
        property string sort
        readonly property bool now: Prefs.filesSort === sort
        height: 28; radius: 8; ring: false; activeFocusOnTab: false
        label: "Order by " + text
        onClicked: if (sort) { if (now) Prefs.filesReversed = !Prefs.filesReversed; else { Prefs.filesSort = sort; Prefs.filesReversed = false; } }
        Row { x: 8; height: parent.height; spacing: 4
            Txt { height: parent.height; text: parent.parent.text; font.pixelSize: Theme.small; color: Theme.dim; strong: parent.parent.now }
            Icon { visible: parent.parent.now; name: Prefs.filesReversed ? "chevron-down" : "chevron-up"; size: 12; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Row {
        id: titles
        x: 36
        Title { width: list.nameWidth; text: "Name"; sort: "name" }
        Title { visible: pane.third; width: 190; text: win.inBin ? "Was in" : "Folder"; hover: "transparent" }
        Title { width: 150; text: pane.win.inBin ? "Deleted" : "Last changed"; sort: "time" }
        Title { visible: pane.wide; width: 80; text: "Size"; sort: "size" }
        Title { visible: pane.wide && !pane.third; width: 100; text: "Kind"; sort: "kind" }
    }
    ListView {
        id: list
        readonly property real nameWidth: width - 48 - 150 - (pane.third ? 190 : 0) - (pane.wide ? 80 : 0) - (pane.wide && !pane.third ? 100 : 0)
        anchors { fill: parent; topMargin: 32 }
        bottomMargin: 10
        clip: true; focus: true; keyNavigationEnabled: false; interactive: false
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: pane.win.ordered; objectProp: "key" }
        delegate: Entry {
            id: row
            win: pane.win
            width: list.width; height: 38
            FileIcon { id: pic; x: 6; anchors.verticalCenter: parent.verticalCenter; size: 26; file: row.modelData; opacity: row.faded ? .45 : 1 }
            Row {
                x: 44; height: parent.height
                Txt { width: list.nameWidth; rightPadding: 14; height: parent.height; text: row.modelData.name; color: row.modelData.name[0] === "." ? Theme.dim : Theme.text; elide: Text.ElideMiddle }
                Txt { visible: pane.third; width: 190; height: parent.height; rightPadding: 12; font.pixelSize: Theme.small; color: Theme.dim; elide: Text.ElideMiddle; text: (row.modelData.from ?? Kinds.parent(row.modelData.path)).replace(Config.home, "Home") }
                Txt { width: 150; height: parent.height; font.pixelSize: Theme.small; color: Theme.dim; text: Kinds.when(row.modelData.time, Clock.now.getTime()) }
                Txt { visible: pane.wide; width: 80; height: parent.height; font.pixelSize: Theme.small; color: Theme.dim; text: row.modelData.dir ? "" : Kinds.size(row.modelData.size) }
                Txt { visible: pane.wide && !pane.third; width: 100; height: parent.height; font.pixelSize: Theme.small; color: Theme.dim; text: Kinds.kind(row.modelData.name, row.modelData.dir) }
            }
        }
        Frame { win: pane.win; view: list; hits: (a, b) => pane.win.ordered.filter((r, i) => i * 38 < b.y && i * 38 + 38 > a.y).map(r => r.path) }
        ScrollMark { view: list }
    }
}
