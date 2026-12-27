import QtQuick
import qs.theme
import qs.services

// Shared behaviour of everything you can press: hover, press spring, keyboard and focus ring.
Rectangle {
    id: root
    property color base: "transparent"
    property color hover: Theme.track
    property bool ring: true
    property alias area: mouse
    readonly property bool hovered: mouse.containsMouse
    signal clicked()
    signal rightClicked()
    signal middleClicked()     // only when area.acceptedButtons has the middle button
    property string label      // spoken name for screen readers
    property string tip        // in the bar: words that appear above it when the mouse rests on it
    onHoveredChanged: if (tip) { if (hovered) Tips.over(root); else Tips.leave(root); }
    Component.onDestruction: if (tip) Tips.leave(root)

    activeFocusOnTab: enabled
    opacity: enabled ? 1 : .45
    radius: Theme.rButton
    color: hovered || mouse.pressed ? hover : base
    scale: press.value
    Behavior on color { ColorAnimation { duration: 140 } }
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    Spring { id: press; to: mouse.pressed ? .955 : 1; up: "feedback"; down: "feedback"; epsilon: .0005 }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button === Qt.RightButton ? root.rightClicked() : e.button === Qt.MiddleButton ? root.middleClicked() : root.clicked()
    }
    Rectangle {
        visible: root.ring && root.activeFocus
        anchors { fill: parent; margins: -2 }
        radius: root.radius + 2
        color: "transparent"
        border { width: 2; color: Theme.accent }
    }
}
