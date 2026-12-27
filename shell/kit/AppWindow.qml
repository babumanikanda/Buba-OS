import QtQuick
import Quickshell
import qs.theme
import qs.services

// The frame of our own programs: glass at the side, a solid sheet for the content, window buttons in the corner.
FloatingWindow {
    id: win
    property alias sidebar: side.data
    property alias header: head.data
    default property alias content: body.data
    property int sideWidth: 208
    readonly property bool narrow: width < 720
    readonly property alias overlay: over     // for menus and dialogs
    implicitWidth: 980; implicitHeight: 640
    minimumSize: Qt.size(560, 400)
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        gradient: Gradient { GradientStop { position: 0; color: Theme.tintA } GradientStop { position: 1; color: Theme.tintB } }
    }
    component Grip: MouseArea {   // moves the window; a double click maximises it, as everywhere else
        property point from
        onPressed: e => from = Qt.point(e.x, e.y)
        onPositionChanged: e => { if (pressed && Math.abs(e.x - from.x) + Math.abs(e.y - from.y) > 6) win.startSystemMove(); }
        onDoubleClicked: Quickshell.execDetached(["buba", "window", "maximize"])
    }
    Grip { width: side.width + 12; height: parent.height }
    WinButtons { id: leftButtons; visible: Prefs.buttonsLeft; x: 14; y: 14; win: win }
    Item {
        id: side
        x: 10; y: Prefs.buttonsLeft ? 52 : 12
        width: win.narrow ? 48 : win.sideWidth; height: parent.height - y - 10
        clip: true
    }
    Rectangle {
        id: sheet
        anchors { fill: parent; leftMargin: side.width + 20; topMargin: 8; rightMargin: 8; bottomMargin: 8 }
        radius: Theme.rCard; color: Theme.sheet
        clip: true
        Grip { width: parent.width; height: 54 }
        Item { id: head; x: 14; y: 8; height: 38; width: parent.width - x - (Prefs.buttonsLeft ? 14 : rightButtons.width + 26) }
        WinButtons { id: rightButtons; visible: !Prefs.buttonsLeft; anchors { right: parent.right; rightMargin: 14 } y: 14; win: win }
        Item { id: body; anchors { fill: parent; topMargin: 54 } }
    }
    Item { id: over; anchors.fill: parent }
    Rectangle {   // words for buttons that are only a picture: beside the sidebar, below the top row
        id: tip
        readonly property Item owner: Tips.item
        readonly property bool mine: Tips.shown && owner !== null && owner.QsWindow.window === win
        property string words
        property point at
        onMineChanged: if (mine) follow()
        onOwnerChanged: if (mine) follow()
        function follow() {
            words = owner.tip;
            const p = owner.mapToItem(over, 0, 0), low = p.y + owner.height + 40 > win.height;
            at = p.x < side.width + 12 ? Qt.point(p.x + owner.width + 10, p.y + (owner.height - height) / 2) : Qt.point(p.x + (owner.width - width) / 2, low ? p.y - height - 6 : p.y + owner.height + 6);
        }
        onWidthChanged: if (mine) follow()
        x: Math.max(6, Math.min(win.width - width - 6, at.x)); y: at.y
        width: says.implicitWidth + 20; height: 28; radius: 9
        color: Theme.menu; border { width: 1; color: Theme.line }
        visible: opacity > 0; opacity: mine ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: tip.mine ? 120 : 80 } }
        Txt { id: says; anchors.centerIn: parent; text: tip.words; font.pixelSize: Theme.small }
    }
}
