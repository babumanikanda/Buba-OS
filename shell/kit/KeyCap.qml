import QtQuick
import qs.theme

// One key on the keyboard.
Rectangle {
    property alias text: t.text
    width: Math.max(26, t.implicitWidth + 14); height: 24; radius: 7
    color: Theme.track; border { width: 1; color: Theme.line }
    Txt { id: t; anchors.centerIn: parent; font.pixelSize: 11; strong: true }
}
