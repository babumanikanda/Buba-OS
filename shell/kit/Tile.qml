import QtQuick
import qs.theme

// Quick settings tile. Press toggles, the chevron opens details when `more` is set.
Pressable {
    id: root
    property string icon
    property string title
    property string status
    property bool on: false
    property bool more: false
    signal details()
    label: title + ", " + status
    implicitHeight: 58
    radius: Theme.rCard
    base: on ? Theme.accentWash : Theme.card
    hover: on ? Qt.alpha(Theme.accent, .24) : Theme.track
    onRightClicked: if (more) details()
    Rectangle {
        id: dot
        x: 10; anchors.verticalCenter: parent.verticalCenter
        width: 36; height: 36; radius: 18
        color: root.on ? Theme.accent : Theme.track
        Behavior on color { ColorAnimation { duration: 140 } }
        Icon { anchors.centerIn: parent; name: root.icon; color: root.on ? Theme.accentInk : Theme.text }
    }
    Column {
        anchors { left: dot.right; leftMargin: 10; right: arrow.visible ? arrow.left : parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 1
        Txt { width: parent.width; text: root.title; strong: true }
        Txt { width: parent.width; text: root.status; color: Theme.dim; font.pixelSize: Theme.small }
    }
    Btn {
        id: arrow
        visible: root.more
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        implicitWidth: 28; quiet: true; icon: "chevron-right"; label: root.title + " details"
        onClicked: root.details()
    }
}
