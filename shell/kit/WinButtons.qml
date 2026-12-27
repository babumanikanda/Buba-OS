import QtQuick
import Quickshell
import qs.theme

// Minimise, maximise and close for our own windows. Other programs get theirs from the title bar in hypr/buba.lua.
// Hyprland ignores a window that asks to be minimised, so this goes through `buba window`. It also tells every window that
// it is maximised, so the button cannot know the real state and always looks the same.
Row {
    id: root
    required property var win
    spacing: 6
    layoutDirection: Prefs.buttonsLeft ? Qt.RightToLeft : Qt.LeftToRight
    component One: Pressable {
        property string glyph
        property bool closes: false
        width: 26; height: 26; radius: 13
        activeFocusOnTab: false
        base: Theme.card
        hover: closes ? Theme.bad : Theme.raised
        Icon { anchors.centerIn: parent; size: parent.glyph === "square" ? 11 : 13; name: parent.glyph; color: parent.closes && parent.hovered ? (Theme.dark ? "#101014" : "#ffffff") : Theme.text }
    }
    One { glyph: "minus"; label: "Minimise"; onClicked: Quickshell.execDetached(["buba", "window", "minimize"]) }
    One { glyph: "square"; label: "Maximise, or back"; onClicked: Quickshell.execDetached(["buba", "window", "maximize"]) }
    One { glyph: "x"; closes: true; label: "Close"; onClicked: root.win.closed() }
}
