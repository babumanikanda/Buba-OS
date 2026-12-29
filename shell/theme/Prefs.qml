pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Choices made from inside the shell, Settings and Files. Each of them is a process of its own, so every one watches the file.
// hypr/buba.lua reads some of the same keys.
Singleton {
    id: root
    property alias dark: data.dark
    property alias motion: data.motion
    property alias blur: data.blur
    property alias dnd: data.dnd
    property alias wallpaper: data.wallpaper
    property alias night: data.night
    property alias layout: data.layout
    property alias buttonsLeft: data.buttonsLeft
    property alias pinned: data.pinned
    property alias launches: data.launches
    property alias hue: data.hue
    property alias saving: data.saving
    property alias welcomed: data.welcomed
    property alias filesGrid: data.filesGrid
    property alias filesHidden: data.filesHidden
    property alias filesSort: data.filesSort
    property alias filesReversed: data.filesReversed

    FileView {
        id: file
        path: Config.stateDir + "/state.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        // Loading takes a moment. A change before it is done would write the defaults over everything that was saved.
        property bool ready: false
        Component.onCompleted: { waitForJob(); ready = true; }
        onAdapterUpdated: if (ready) writeAdapter()
        onSaved: Quickshell.execDetached(["buba", "sync"])
        JsonAdapter {
            id: data
            property bool dark: true
            property string motion: "full"   // full | calm | reduced
            property string blur: "full"     // full | light | off
            property bool dnd: false
            property string wallpaper: ""
            property string night: "off"     // off | on | evening
            property string layout: "tile"   // tile: windows side by side | float: free windows
            property bool buttonsLeft: false // window buttons on the left, as on a Mac
            property var pinned: ["buba.files", "firefox", "foot", "buba.settings"]
            property var launches: ({})      // how often each app was started, for the order in the launcher
            property real hue: 0.72          // written by the shell for hypr/buba.lua
            property bool saving: false      // the same: true while the desktop saves power
            property bool welcomed: false
            property bool filesGrid: true
            property bool filesHidden: false
            property string filesSort: "name"   // name | time | size | kind
            property bool filesReversed: false
        }
    }
}
