import QtQuick
import qs.theme

// The only glass in the kit. Hyprland blurs what is behind it; see hypr/buba.lua.
Item {
    id: root
    property real radius: Theme.rSmall
    property real spread: 36
    default property alias content: body.data

    ShaderEffect {
        anchors { fill: parent; margins: -root.spread }
        readonly property real radius: root.radius
        readonly property real pad: root.spread
        readonly property real shadow: Theme.shadow
        readonly property size size: Qt.size(width, height)
        readonly property color tintA: Theme.tintA
        readonly property color tintB: Theme.tintB
        readonly property color rimA: Theme.rimA
        readonly property color rimB: Theme.rimB
        fragmentShader: "glass.frag.qsb"
    }
    Item { id: body; anchors.fill: parent }
}
