import QtQuick
import qs.theme

// 38 high, fully rounded. Value is 0..1; drag, wheel and arrow keys all call moved().
Rectangle {
    id: root
    property real value: 0
    property string icon
    property string label
    property bool dimmed: false
    signal moved(real v)
    signal iconClicked()
    function nudge(d) { moved(Math.max(0, Math.min(1, value + d))); }

    implicitHeight: 38
    radius: height / 2
    color: Theme.track
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Keys.onLeftPressed: nudge(-.05)
    Keys.onRightPressed: nudge(.05)

    Spring { id: fill; to: Math.max(0, Math.min(1, root.value)); up: "feedback"; down: "feedback"; epsilon: .001 }
    Rectangle {
        height: parent.height; radius: root.radius
        width: height + (parent.width - height) * (drag.pressed ? root.value : fill.value)
        color: root.dimmed ? Theme.raised : Theme.accent
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function put(x) { root.moved(Math.max(0, Math.min(1, (x - root.height / 2) / (root.width - root.height)))); }
        onPositionChanged: e => put(e.x)
        onPressed: e => { if (e.x > root.height) put(e.x); }
        onClicked: e => { if (e.x <= root.height) root.iconClicked(); }
        onWheel: w => root.nudge(w.angleDelta.y > 0 ? .05 : -.05)
    }
    Icon { x: 11; anchors.verticalCenter: parent.verticalCenter; size: 16; name: root.icon; color: root.dimmed ? Theme.text : Theme.accentInk }
    Txt {
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        text: Math.round(root.value * 100)
        font.pixelSize: Theme.small
        // sits on accent once the fill passes under it
        color: !root.dimmed && root.value > .9 ? Theme.accentInk : Theme.text
    }
    Rectangle {
        visible: root.activeFocus
        anchors { fill: parent; margins: -2 }
        radius: height / 2; color: "transparent"
        border { width: 2; color: Theme.accent }
    }
}
