//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.theme
import qs.services
import qs.bar

ShellRoot {
    id: root

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property ShellScreen modelData
            screen: modelData
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            color: "black"
            WlrLayershell.namespace: "buba-wallpaper"
            WlrLayershell.layer: WlrLayer.Background
            mask: Region {}
            Image {
                anchors.fill: parent
                source: "file://" + Theme.wallpaper
                sourceSize: Qt.size(parent.width * Screen.devicePixelRatio, 0)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
    }
    Variants { model: Quickshell.screens; Bar {} }

    // Commands from hypr/buba.lua and bin/buba:  buba ipc <target> <function> [args]
    IpcHandler {
        target: "ui"
        function toggle(panel: string): void { Ui.toggle(panel, ""); }
        function close(): void { Ui.close(); }
        function panel(): string { return Ui.panel; }
    }
    IpcHandler {
        target: "media"
        function toggle(): void { Media.player?.togglePlaying(); }
        function next(): void { Media.player?.next(); }
        function previous(): void { Media.player?.previous(); }
    }
    IpcHandler {
        target: "volume"
        function up(): void { Audio.set(Audio.volume + .05); root.volumeOsd(); }
        function down(): void { Audio.set(Audio.volume - .05); root.volumeOsd(); }
        function mute(): void { Audio.toggleMute(); root.volumeOsd(); }
        function mic(): void { Audio.toggleMic(); Osd.show("music", -1, Audio.source?.audio?.muted ? "Microphone off" : "Microphone on"); }
    }
    IpcHandler {
        target: "brightness"
        function up(): void { Brightness.step(.05); show(); }
        function down(): void { Brightness.step(-.05); show(); }
        function show(): void {
            if (Brightness.available) Osd.show("sun", Brightness.value, Math.round(Brightness.value * 100) + "%");
            else if (Brightness.known) Osd.show("sun", -1, "This screen has no brightness control");
        }
    }
    // Singletons load on first use. Read the backlight now, so the first key press starts from the real level.
    readonly property bool backlight: Brightness.available
    IpcHandler {
        target: "prefs"
        function dark(on: bool): void { Prefs.dark = on; }
        function toggleDark(): void { Prefs.dark = !Prefs.dark; }
        function blur(level: string): void { if (["full", "light", "off"].includes(level)) Prefs.blur = level; }
        function motion(level: string): void { if (["full", "calm", "reduced"].includes(level)) Prefs.motion = level; }
        function wallpaper(path: string): void { Prefs.wallpaper = path; }
        function night(on: bool): void { Night.on = on; }
    }
    IpcHandler { target: "timer"; function start(minutes: int): void { Countdown.start(minutes); } function stop(): void { Countdown.stop(); } }

    function volumeOsd() { Osd.show(Audio.icon, Audio.muted ? 0 : Audio.volume, Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"); }

    Connections {
        target: Power
        function onLowChanged() { if (Power.low) root.warn("Battery low", Math.round(Power.level * 100) + "% left. Plug in soon.", "normal"); }
        function onCriticalChanged() { if (Power.critical) root.warn("Battery very low", "Save your work and plug in now.", "critical"); }
    }
    function warn(title, body, urgency) { Quickshell.execDetached(["notify-send", "-a", Config.name, "-u", urgency, title, body]); }
}
