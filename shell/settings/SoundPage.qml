import QtQuick
import qs.theme
import qs.kit
import qs.services
import qs.panels

Page {
    Group {
        title: "Output"
        Item { width: parent.width; height: 50; FatSlider { anchors { fill: parent; margins: 6 } enabled: Audio.ready; label: "Volume"; icon: Audio.icon; value: Audio.volume; dimmed: Audio.muted; onMoved: v => Audio.set(v); onIconClicked: Audio.toggleMute() } }
        SoundList { width: parent.width }
    }
    Group {
        title: "Microphone"
        Item { visible: !!Audio.source; width: parent.width; height: 50; FatSlider { anchors { fill: parent; margins: 6 } label: "Microphone"; icon: Audio.micMuted ? "mic-off" : "mic"; value: Audio.micVolume; dimmed: Audio.micMuted; onMoved: v => Audio.setMic(v); onIconClicked: Audio.toggleMic() } }
        SoundList { width: parent.width; input: true }
    }
}
