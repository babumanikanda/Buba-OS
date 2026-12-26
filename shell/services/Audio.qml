pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool ready: sink?.ready ?? false
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property string icon: muted || !ready ? "volume-x" : volume > .5 ? "volume-2" : volume > .01 ? "volume-1" : "volume"

    PwObjectTracker { objects: [root.sink, root.source].concat(root.sinks) }

    function label(n) { return n?.nickname || n?.description || n?.name || "No output"; }
    function set(v) { if (ready) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)); } }
    function toggleMute() { if (ready) sink.audio.muted = !muted; }
    function toggleMic() { if (source?.audio) source.audio.muted = !source.audio.muted; }
    function use(n) { Pipewire.preferredDefaultAudioSink = n; }
}
