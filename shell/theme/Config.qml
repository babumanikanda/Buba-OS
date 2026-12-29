pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// User settings, read from ~/.config/buba/config.json and reloaded when the file changes.
// The Settings app writes them. Writing replaces the whole file, so every key that buba.lua or bin/buba reads is listed here.
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || home + "/.config") + "/buba"
    readonly property string dataDir: (Quickshell.env("XDG_DATA_HOME") || home + "/.local/share") + "/buba"
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || home + "/.local/state") + "/buba"
    readonly property bool safe: Quickshell.env("BUBA_SAFE") === "1"
    readonly property bool plain: safe || Quickshell.env("BUBA_PLAIN") === "1"     // no graphics driver, see bin/buba
    readonly property string shellDir: Quickshell.shellDir

    // A bare name is one of our own pictures. Their folder moves with every update, so the full path is never saved.
    function picture(v) { return !v || v.includes("/") ? v : shellDir + "/../wallpapers/" + v + ".png"; }

    property alias name: data.name
    property alias terminal: data.terminal
    property alias wallpaper: data.wallpaper
    property alias hour24: data.hour24
    property alias nightTemperature: data.nightTemperature
    property alias lowBattery: data.lowBattery
    property alias criticalBattery: data.criticalBattery
    property alias saveOnBattery: data.saveOnBattery
    property alias statsSeconds: data.statsSeconds
    property alias keyboard: data.keyboard
    property alias scale: data.scale
    property alias naturalScroll: data.naturalScroll
    property alias tapToClick: data.tapToClick
    property alias lockMinutes: data.lockMinutes
    property alias sleepMinutes: data.sleepMinutes

    FileView {
        path: root.configDir + "/config.json"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
        property bool ready: false             // as in Prefs.qml: never write before the file was read
        Component.onCompleted: { waitForJob(); ready = true; }
        onAdapterUpdated: if (ready) writeAdapter()
        onSaved: Quickshell.execDetached(["buba", "sync"])
        JsonAdapter {
            id: data
            property string name: "Buba OS"
            property string terminal: "foot"
            property string browser: "buba browser"
            property string files: "buba files"
            property string keyboard: "us"
            property var scale: "auto"           // "auto" or a number
            property bool naturalScroll: true
            property bool tapToClick: true
            property int lockMinutes: 5          // 0 means never
            property int sleepMinutes: 15        // only while the battery is in use
            property string wallpaper: ""
            property bool hour24: false
            property int nightTemperature: 4200
            property int lowBattery: 20
            property int criticalBattery: 8
            property bool saveOnBattery: true
            property int statsSeconds: 3
        }
    }
}
