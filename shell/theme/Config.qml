pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// User settings, read from ~/.config/buba/config.json and reloaded when the file changes.
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config") + "/buba"
    readonly property string dataDir: (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share") + "/buba"
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || home + "/.local/state") + "/buba"
    readonly property bool safe: Quickshell.env("BUBA_SAFE") === "1"
    readonly property string shellDir: Quickshell.shellDir

    property alias name: data.name
    property alias terminal: data.terminal
    property alias wallpaper: data.wallpaper
    property alias hour24: data.hour24
    property alias nightTemperature: data.nightTemperature
    property alias lowBattery: data.lowBattery
    property alias criticalBattery: data.criticalBattery
    property alias statsSeconds: data.statsSeconds

    FileView {
        path: root.configDir + "/config.json"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        JsonAdapter {
            id: data
            property string name: "Buba OS"
            property string terminal: "foot"
            property string wallpaper: ""
            property bool hour24: false
            property int nightTemperature: 4200
            property int lowBattery: 20
            property int criticalBattery: 8
            property int statsSeconds: 3
        }
    }
}
