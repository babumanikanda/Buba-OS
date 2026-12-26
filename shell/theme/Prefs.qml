pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Choices made from inside the shell. hypr/buba.lua reads "blur" from the same file.
Singleton {
    id: root
    property alias dark: data.dark
    property alias motion: data.motion
    property alias blur: data.blur
    property alias dnd: data.dnd
    property alias wallpaper: data.wallpaper

    FileView {
        id: file
        path: Config.stateDir + "/state.json"
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onSaved: Quickshell.execDetached(["buba", "sync"])
        JsonAdapter {
            id: data
            property bool dark: true
            property string motion: "full"   // full | calm | reduced
            property string blur: "full"     // full | light | off
            property bool dnd: false
            property string wallpaper: ""
        }
    }
}
