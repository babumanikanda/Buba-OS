import QtQuick
import qs.theme

// On or off. The whole row is usually the target; see Line.qml.
Pressable {
    id: root
    property bool on: false
    signal toggled(bool on)
    implicitWidth: 44; implicitHeight: 26; radius: 13
    base: on ? Theme.accent : Theme.track
    hover: on ? Qt.lighter(Theme.accent, 1.06) : Theme.raised
    border { width: on ? 0 : 1; color: Theme.line }
    Accessible.role: Accessible.CheckBox
    Accessible.checked: on
    onClicked: toggled(!on)
    Spring { id: at; to: root.on ? 21 : 3; up: "follow"; down: "follow" }
    Rectangle { x: at.value; y: 3; width: 20; height: 20; radius: 10; color: root.on ? Theme.accentInk : Theme.dark ? "#e8e8ee" : "#ffffff" }
}
