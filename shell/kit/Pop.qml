import QtQuick
import qs.theme

// A small panel that scales up from the point of the control that opened it.
Glass {
    id: root
    property bool open: false
    property real originX: width / 2
    property alias sourceComponent: loader.sourceComponent
    radius: Theme.rSmall
    width: (loader.item?.implicitWidth ?? 0) + Theme.pad * 2
    height: h.value
    visible: opacity > 0
    opacity: open ? 1 : 0
    transform: Scale { origin.x: root.originX; origin.y: root.height; xScale: s.value; yScale: s.value }
    Behavior on opacity { NumberAnimation { duration: root.open ? 150 : 80 } }
    Spring { id: s; to: root.open ? 1 : .9; epsilon: .0005 }
    Spring { id: h; to: (loader.item?.implicitHeight ?? 0) + Theme.pad * 2; up: "follow" }
    // First size must not animate from zero.
    onVisibleChanged: if (visible) { h.jump(); loader.item?.forceActiveFocus(); }   // Tab starts in the panel, not on the bar
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // clicks on bare glass stay here
    Item {
        anchors.fill: parent; clip: true
        Loader { id: loader; x: Theme.pad; y: Theme.pad; active: root.open || root.visible; focus: true; onLoaded: h.jump() }
    }
}
