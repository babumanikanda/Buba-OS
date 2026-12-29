//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.theme
import qs.kit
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
            Image {
                anchors.fill: parent
                source: "file://" + Theme.wallpaper
                sourceSize: Qt.size(parent.width * Screen.devicePixelRatio, 0)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: e => desk.show(e.x, e.y, [
                    { icon: "wallpaper", text: "Change the wallpaper", run: () => root.run(["buba", "settings", "look"]) },
                    { icon: "settings-2", text: "Settings", hint: "Super I", run: () => root.run(["buba", "settings"]) },
                    { line: true },
                    { icon: "folder", text: "Files", hint: "Super E", run: () => root.run(["buba", "files"]) },
                    { icon: "terminal", text: "Terminal", hint: "Super Enter", run: () => root.run([Config.terminal]) },
                    { icon: "camera", text: "Picture of an area", hint: "Print", run: () => root.run(["buba", "shot", "area"]) }
                ])
            }
            Popup { id: desk }
        }
    }
    function run(cmd) { Quickshell.execDetached(cmd); }
    Variants { model: Quickshell.screens; Bar {} }

    // Night light runs in this process and may be due at any time. The title bars take the colour of the wallpaper from the file.
    readonly property bool night: Night.on
    readonly property real hue: Math.round(Theme.hue * 1000) / 1000
    onHueChanged: Prefs.hue = hue
    readonly property bool saving: Power.saving
    onSavingChanged: Prefs.saving = saving
    Component.onCompleted: Prefs.saving = saving      // what the last session left there may be wrong by now
    Timer { running: !Prefs.welcomed && !Config.safe; interval: 1500; onTriggered: if (!Ui.panel) Ui.toggle("welcome", "") }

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
        function night(on: bool): void { Prefs.night = on ? "on" : "off"; }
    }
    IpcHandler { target: "timer"; function start(minutes: int): void { Countdown.start(minutes); } function stop(): void { Countdown.stop(); } }

    function volumeOsd() { Osd.show(Audio.icon, Audio.muted ? 0 : Audio.volume, Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"); }

    property int modeBefore: -1
    Connections {
        target: Power
        function onLowChanged() {
            if (!Power.low) return;
            root.warn("Battery low", Math.round(Power.level * 100) + "% left. Plug in soon.", "normal");
            if (!Config.saveOnBattery || Power.profile === PowerProfile.PowerSaver) return;
            root.modeBefore = Power.profile;
            Power.setProfile(PowerProfile.PowerSaver);
        }
        function onChargingChanged() {      // back to the mode from before the battery was low, unless somebody chose another one
            if (!Power.charging || root.modeBefore < 0) return;
            if (Power.profile === PowerProfile.PowerSaver) Power.setProfile(root.modeBefore);
            root.modeBefore = -1;
        }
        function onCriticalChanged() { if (Power.critical) root.warn("Battery very low", "Save your work and plug in now.", "critical"); }
    }
    function warn(title, body, urgency) { Quickshell.execDetached(["notify-send", "-a", Config.name, "-u", urgency, title, body]); }
}
