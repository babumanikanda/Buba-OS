import QtQuick
import qs.theme

Rectangle {
    id: root
    property alias text: input.text
    property alias input: input
    property string placeholder
    property string icon
    property bool secret: false
    signal accepted()
    // TextInput passes Enter on after accepted(). Stop it here, or it also presses the row that the field sits in.
    Keys.onReturnPressed: {}
    Keys.onEnterPressed: {}
    implicitHeight: 38
    radius: Theme.rButton
    color: Theme.track
    border { width: input.activeFocus ? 1.5 : 0; color: Theme.accent }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: input.forceActiveFocus() }   // the icon and the edges too
    Icon { id: glyph; visible: root.icon; name: root.icon; x: 12; size: 16; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
    TextInput {
        id: input
        anchors { left: glyph.visible ? glyph.right : parent.left; leftMargin: glyph.visible ? 9 : 13; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        color: Theme.text; clip: true; selectByMouse: true
        selectionColor: Theme.accent; selectedTextColor: Theme.accentInk
        font { family: Theme.font; pixelSize: Theme.body }
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        activeFocusOnTab: true
        onAccepted: root.accepted()
        Accessible.name: root.placeholder
        Txt { visible: !input.text; text: root.placeholder; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
    }
}
