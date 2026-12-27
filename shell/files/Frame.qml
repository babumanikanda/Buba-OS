import QtQuick
import qs.theme

// Below the files: click to select nothing, drag to select with a frame, right-click for the folder's own menu, wheel to scroll.
MouseArea {
    id: root
    required property var win
    required property var view
    required property var hits         // (top left, bottom right) in the content -> paths
    property point from
    parent: view
    anchors.fill: parent
    z: -1
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    function put(y) { view.contentY = Math.max(-view.topMargin, Math.min(Math.max(-view.topMargin, view.contentHeight - view.height + view.bottomMargin), y)); }
    onPressed: e => { win.takeKeys(); from = Qt.point(e.x, e.y + view.contentY); if (!(e.modifiers & Qt.ControlModifier)) win.choose([]); }
    onClicked: e => { if (e.button === Qt.RightButton) { const p = mapToItem(win.overlay, e.x, e.y); win.menuHere(p.x, p.y); } }
    onPositionChanged: e => {
        if (!(pressedButtons & Qt.LeftButton)) return;
        if (e.y < 0) put(view.contentY - 14); else if (e.y > height) put(view.contentY + 14);
        const y = e.y + view.contentY;
        box.x = Math.min(from.x, e.x); box.width = Math.abs(from.x - e.x);
        box.y = Math.min(from.y, y) - view.contentY; box.height = Math.abs(from.y - y);
        const p = {};
        hits(Qt.point(box.x, Math.min(from.y, y)), Qt.point(box.x + box.width, Math.max(from.y, y))).forEach(x => p[x] = true);
        win.picked = p;
    }
    Rectangle { id: box; visible: root.pressed && width + height > 8; z: 5; radius: 4; color: Theme.accentWash; border { width: 1; color: Theme.accent } }
    WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => root.put(root.view.contentY - (e.pixelDelta.y || e.angleDelta.y * .9)) }
}
