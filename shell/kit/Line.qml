import QtQuick
import qs.theme

// One setting: icon, title and explanation on the left, its control on the right. With `on` it is a switch and the whole row works.
Pressable {
    id: root
    property string icon
    property string title
    property string sub
    property bool toggle: false
    property bool on: false
    property bool go: false        // shows a chevron: the row leads somewhere
    default property alias control: tail.data
    signal toggled(bool on)
    readonly property bool active: toggle || go
    label: title + (sub ? ", " + sub : "")
    width: parent?.width ?? 400
    implicitHeight: Math.max(54, words.implicitHeight + 20)
    radius: Theme.rButton
    hover: active ? Theme.card : "transparent"
    activeFocusOnTab: active
    area.cursorShape: active ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: if (toggle) toggled(!on)
    Icon { id: glyph; visible: root.icon; name: root.icon; x: 12; size: 18; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
    Column {
        id: words
        anchors { left: parent.left; leftMargin: root.icon ? 44 : 12; right: tail.left; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 2
        Txt { width: parent.width; text: root.title; strong: true }
        Txt { visible: text; width: parent.width; text: root.sub; color: Theme.dim; font.pixelSize: Theme.small; wrapMode: Text.Wrap }
    }
    Row {
        id: tail
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 8
        Switch { visible: root.toggle; on: root.on; label: root.title; ring: false; activeFocusOnTab: false; onToggled: v => root.toggled(v) }
        Icon { visible: root.go; name: "chevron-right"; size: 16; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
    }
}
