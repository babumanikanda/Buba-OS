import QtQuick
import qs.theme

// A thin scroll bar at the right edge that can also be dragged.
Rectangle {
    id: root
    required property var view
    readonly property real part: view.height / Math.max(1, view.contentHeight + view.topMargin + view.bottomMargin)
    parent: view
    visible: part < 1
    z: 6
    anchors { right: parent.right; rightMargin: 1 }
    width: grab.containsMouse || grab.pressed ? 8 : 5; radius: width / 2
    height: Math.max(30, view.height * part)
    y: (view.height - height) * Math.max(0, Math.min(1, (view.contentY + view.topMargin) / Math.max(1, view.contentHeight + view.topMargin + view.bottomMargin - view.height)))
    color: grab.pressed ? Theme.dim : Theme.dark ? Qt.rgba(1, 1, 1, .22) : Qt.rgba(0, 0, 0, .20)
    MouseArea {
        id: grab
        property real at
        anchors { fill: parent; margins: -4 }
        hoverEnabled: true
        onPressed: e => at = e.y
        onPositionChanged: e => { if (pressed) { const f = Math.max(0, Math.min(1, (root.y + e.y - at) / (root.view.height - root.height))); root.view.contentY = -root.view.topMargin + f * (root.view.contentHeight + root.view.topMargin + root.view.bottomMargin - root.view.height); } }
    }
}
