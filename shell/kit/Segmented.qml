import QtQuick
import qs.theme

// Sunken track with one raised cell. options: [{ value, text, icon }]
Rectangle {
    id: root
    property var options: []
    property var value
    signal picked(var v)
    readonly property int index: Math.max(0, options.findIndex(o => o.value === value))
    readonly property real cell: (width - 6) / Math.max(1, options.length)
    implicitHeight: 36
    radius: Theme.rButton
    color: Theme.track
    Spring { id: at; to: root.index * root.cell; up: "follow"; down: "follow" }
    Rectangle { x: 3 + at.value; y: 3; width: root.cell; height: parent.height - 6; radius: 9.5; color: Theme.raised }
    Row {
        x: 3; y: 3
        Repeater {
            model: root.options
            Pressable {
                required property var modelData
                width: root.cell; height: root.height - 6; radius: 9.5
                hover: "transparent"
                label: modelData.text
                onClicked: root.picked(modelData.value)
                Row {
                    anchors.centerIn: parent; spacing: 6
                    Icon { visible: !!modelData.icon; name: modelData.icon ?? ""; size: 14; anchors.verticalCenter: parent.verticalCenter }
                    Txt { text: modelData.text; strong: modelData.value === root.value; font.pixelSize: Theme.small; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
    }
}
