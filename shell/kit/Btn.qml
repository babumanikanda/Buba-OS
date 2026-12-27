import QtQuick
import qs.theme

// Text and/or icon button. `on` means active or primary and is the only use of accent.
Pressable {
    id: root
    property string text
    property string icon
    property bool on: false
    property bool quiet: false
    property bool danger: false
    property int iconSize: 16
    property int font_: Theme.body
    readonly property color ink: on ? Theme.accentInk : danger ? Theme.bad : Theme.text
    label: text
    tip: text ? "" : label       // a button that is only a picture says what it does
    implicitHeight: 34
    implicitWidth: text ? row.implicitWidth + 28 : 34
    base: on ? Theme.accent : quiet ? "transparent" : Theme.track
    hover: on ? Qt.lighter(Theme.accent, 1.06) : Theme.raised
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Icon { visible: root.icon; name: root.icon; size: root.iconSize; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: root.text; text: root.text; strong: true; font.pixelSize: root.font_; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
    }
}
