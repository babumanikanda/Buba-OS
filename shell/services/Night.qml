pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// Night light is on exactly while hyprsunset runs, so a shell crash can never leave the screen orange.
// Only the shell uses this. Settings changes Prefs.night, and the shell follows.
Singleton {
    id: root
    readonly property int hour: Clock.now.getHours()
    readonly property bool wanted: Prefs.night === "on" || Prefs.night === "evening" && (hour >= 19 || hour < 6)
    property bool broken: false            // it ended by itself: do not start it again and again
    readonly property bool on: wanted && !broken
    onWantedChanged: broken = false
    function toggle() { Prefs.night = on ? "off" : "on"; }
    readonly property int warmth: Config.nightTemperature
    onWarmthChanged: if (on) Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(warmth)])
    Process { running: root.on; command: ["hyprsunset", "-t", String(Config.nightTemperature)]; onExited: if (root.wanted) root.broken = true }
}
