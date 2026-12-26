pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which panel is open, and on which screen. Only one panel is open at a time.
Singleton {
    id: root
    property string panel: ""     // "" | home | launcher | clipboard | quick | power
    property string screen: ""
    readonly property string focusedScreen: Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? ""

    function toggle(name, onScreen) {
        const s = onScreen || focusedScreen;
        if (panel === name && screen === s) { close(); return; }
        screen = s;
        panel = name;
    }
    function close() { panel = ""; }
    function isOpen(name, s) { return panel === name && screen === s; }
}
