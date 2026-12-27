import QtQuick
import qs.theme
import qs.kit
import "Kinds.js" as Kinds

// What a file does under the mouse, the same in both views: select, open, menu, drag, and take a drop when it is a folder.
Rectangle {
    id: root
    required property var win
    required property var modelData
    required property int index
    readonly property bool picked: !!win.picked[modelData.path]
    readonly property bool faded: Jobs.cut && Jobs.held.includes(modelData.path)
    radius: Theme.rButton
    color: over.containsDrag ? Theme.accentWash : picked ? Theme.accentWash : mouse.containsMouse ? Theme.card : "transparent"
    border { width: over.containsDrag || win.cursor === index && board ? 1.5 : 0; color: Theme.accent }
    readonly property bool board: GridView.view?.activeFocus || ListView.view?.activeFocus || false
    Accessible.role: Accessible.ListItem
    Accessible.name: modelData.name
    Accessible.selected: picked

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        drag.target: root.win.inBin ? null : ghost
        drag.threshold: 8
        property bool late: false        // pressed on something selected: the others stay until it is clear that this is no drag
        onPressed: e => {
            root.win.takeKeys();
            late = root.picked && !e.modifiers;
            if (e.button === Qt.MiddleButton) return;
            if (!late) root.win.press(root.index, e.button === Qt.RightButton && root.picked ? Qt.NoModifier : e.modifiers);
            root.grabToImage(r => ghost.picture = r.url);
            ghost.uris = root.win.chosen.map(r => Kinds.uri(r.path)).join("\r\n");
        }
        onClicked: e => {
            if (e.button === Qt.RightButton) { const p = mapToItem(root.win.overlay, e.x, e.y); root.win.menuFor(p.x, p.y); }
            else if (e.button === Qt.MiddleButton) { if (root.modelData.dir) root.win.another(root.modelData.path); }
            else if (late) root.win.press(root.index, 0);
        }
        onDoubleClicked: e => { if (e.button === Qt.LeftButton) root.win.open(root.modelData); }
    }
    Item {
        id: ghost
        property string uris
        property url picture
        width: 1; height: 1
        Drag.active: mouse.drag.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction | Qt.MoveAction
        Drag.proposedAction: Qt.CopyAction
        Drag.imageSource: picture
        Drag.hotSpot: Qt.point(root.width / 2, root.height / 2)
        Drag.mimeData: ({ "text/uri-list": uris })
        Drag.onDragFinished: { x = 0; y = 0; }
    }
    DropArea {
        id: over
        anchors.fill: parent
        enabled: root.modelData.dir && !root.win.inBin && !root.picked
        onEntered: d => d.accepted = d.hasUrls
        onDropped: d => root.win.drop(d, root.modelData.path)
    }
}
