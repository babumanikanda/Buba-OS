import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services

// Where sound goes to, or with `input` where it comes from. Used by quick settings and by Settings.
Column {
    id: root
    property bool input: false
    readonly property var nodes: input ? Audio.sources : Audio.sinks
    readonly property var chosen: input ? Audio.source : Audio.sink
    spacing: 2
    Txt { visible: root.nodes.length === 0; width: root.width; height: 60; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; text: root.input ? "No microphone found" : "No sound output found" }
    Repeater {
        model: ScriptModel { values: root.nodes }
        Pressable {
            id: out
            required property var modelData
            readonly property bool current: modelData === root.chosen
            width: root.width; height: 44; label: Audio.label(modelData)
            onClicked: root.input ? Audio.useSource(modelData) : Audio.use(modelData)
            Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; name: root.input ? "mic" : "volume-2"; color: out.current ? Theme.accent : Theme.text }
            Txt { x: 40; width: root.width - 84; height: 44; text: Audio.label(out.modelData); strong: out.current }
            Icon { visible: out.current; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } name: "check"; color: Theme.accent }
        }
    }
}
