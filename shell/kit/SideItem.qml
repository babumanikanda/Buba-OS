import QtQuick
import qs.theme

// One entry of a sidebar. In a narrow window only the icon stays.
Pressable {
    id: root
    property string icon
    property string text
    property bool on: false
    property bool slim: false
    default property alias extra: tail.data
    label: text
    tip: slim ? label : ""
    width: parent?.width ?? 200; height: 36
    radius: Theme.rButton
    base: on ? Theme.track : "transparent"
    hover: on ? Theme.track : Theme.card
    Accessible.role: Accessible.PageTab
    Accessible.selected: on
    Icon { x: root.slim ? (parent.width - width) / 2 : 12; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 17; color: root.on ? Theme.accent : Theme.text }
    Txt { visible: !root.slim; x: 40; width: parent.width - 48 - tail.width; anchors.verticalCenter: parent.verticalCenter; text: root.text; strong: root.on }
    Row { id: tail; visible: !root.slim; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } }
}
