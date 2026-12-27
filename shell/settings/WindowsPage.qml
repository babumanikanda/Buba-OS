import QtQuick
import qs.theme
import qs.kit

Page {
    id: page
    component Choice: Pressable {
        id: c
        property bool now: false
        property string title
        property string sub
        property var boxes: []        // [x, y, width, height] in percent
        width: (page.width - 32) / 2; height: 176; radius: 14; label: title + ", " + sub
        Rectangle {
            id: small
            x: 10; y: 10; width: parent.width - 20; height: 96; radius: 10; color: Theme.track; clip: true
            Repeater {
                model: c.boxes
                Rectangle {
                    required property var modelData
                    x: small.width * modelData[0] / 100; y: small.height * modelData[1] / 100; width: small.width * modelData[2] / 100; height: small.height * modelData[3] / 100
                    radius: 6; color: Theme.menu; border { width: 1; color: Theme.line }
                    Row { anchors { right: Prefs.buttonsLeft ? undefined : parent.right; left: Prefs.buttonsLeft ? parent.left : undefined; margins: 6 } y: 6; spacing: 3; Repeater { model: 3; Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.accent } } }
                }
            }
        }
        Txt { x: 14; y: 114; text: c.title; strong: true }
        Txt { x: 14; y: 132; width: parent.width - 28; text: c.sub; color: Theme.dim; font.pixelSize: Theme.small; wrapMode: Text.Wrap; maximumLineCount: 2 }
        Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border { width: c.now ? 3 : 0; color: Theme.accent } }
    }
    Group {
        title: "New windows"
        note: "Super+T changes one window from one way to the other."
        Row {
            x: 4; topPadding: 4; bottomPadding: 4; spacing: 8
            Choice { now: Prefs.layout === "tile"; title: "Side by side"; sub: "They share the screen and never cover each other"; boxes: [[4, 7, 45, 86], [51, 7, 45, 41], [51, 52, 45, 41]]; onClicked: Prefs.layout = "tile" }
            Choice { now: Prefs.layout === "float"; title: "Free"; sub: "They lie on top of each other, as in Windows"; boxes: [[8, 10, 52, 58], [36, 28, 54, 60]]; onClicked: Prefs.layout = "float" }
        }
    }
    Group {
        title: "Title bar"
        Line { icon: "app-window-mac"; title: "Window buttons"; sub: "Minimise, maximise and close"; Segmented { width: 170; value: Prefs.buttonsLeft; options: [{ value: true, text: "Left" }, { value: false, text: "Right" }]; onPicked: v => Prefs.buttonsLeft = v } }
    }
    Group {
        title: "Good to know"
        Line { icon: "minus"; title: "Minimised windows stay in the bar"; sub: "Press their icon to bring them back." }
        Line { icon: "maximize-2"; title: "Double-click a title bar to maximise"; sub: "Do it again to go back. Super+M does the same." }
        Line { icon: "move-horizontal"; title: "Hold Super and drag"; sub: "Left button moves a window from anywhere inside it, right button changes its size." }
    }
}
