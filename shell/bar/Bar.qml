import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.theme
import qs.kit
import qs.services
import qs.pill
import qs.panels

// One floating bar per screen. The window is tall so panels can grow inside it;
// the mask lets clicks through everywhere that is not glass.
PanelWindow {
    id: win
    required property ShellScreen modelData
    readonly property string name: modelData.name
    readonly property bool open: Ui.screen === name && Ui.panel !== ""
    screen: modelData
    color: "transparent"
    anchors { left: true; right: true; bottom: true }
    // Fixed height on purpose: resizing a layer surface shows one frame of the old buffer at the
    // new size, and the whole bar flashes at the top of the screen.
    implicitHeight: Math.min(modelData.height, 700)
    exclusiveZone: Theme.pill + Theme.gap
    WlrLayershell.namespace: "buba-bar"
    WlrLayershell.layer: WlrLayer.Top
    readonly property bool busy: open || menu.open      // catches all clicks and keys
    WlrLayershell.keyboardFocus: busy ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    mask: Region {
        regions: [
            Region { item: left }, Region { item: right },
            Region { item: pill },
            Region { item: quick.visible ? quick : null },
            Region { width: win.busy ? win.width : 0; height: win.busy ? win.height : 0 }
        ]
    }

    // A click outside an open panel closes it: this window catches the clicks around the panel, a second,
    // empty window catches the rest of the screen. HyprlandFocusGrab is not used, because together with
    // exclusive keyboard focus it closes the panel by itself as soon as another window is open.
    LazyLoader {
        active: win.busy && win.modelData.height > win.height
        PanelWindow {
            screen: win.modelData
            anchors { left: true; right: true; top: true }
            implicitHeight: win.modelData.height - win.height
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "buba-outside"
            WlrLayershell.layer: WlrLayer.Top
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: { menu.close(); Ui.close(); } }
        }
    }
    onOpenChanged: Tips.hide()
    Connections {
        target: Hyprland
        function onFocusedMonitorChanged() { if (win.open && Hyprland.focusedMonitor?.name !== win.name) Ui.close(); }
    }

    Item {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.close()
        MouseArea { anchors.fill: parent; enabled: win.open; acceptedButtons: Qt.AllButtons; onPressed: Ui.close() }

        // Side islands slide apart when the pill grows, and fade if they run out of screen.
        Row {
            id: left
            readonly property real wanted: pill.x - Theme.gap - width
            x: Math.max(Theme.gap, wanted)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.gap + (Theme.pill - Theme.island) / 2
            spacing: Theme.gap
            opacity: Math.max(0, Math.min(1, 1 - (x - wanted) / 60))
            visible: opacity > 0
            Island {
                inset: 6
                spacing: 4
                Btn {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 30; implicitHeight: 30; radius: 15
                    quiet: true; icon: "layout-grid"; label: "Launcher"; tip: "Apps, files and sums"
                    onClicked: Ui.toggle("launcher", win.name)
                }
                Workspaces { screen: win.name }
                Item { width: 2; height: 1 }
            }
            Island { inset: 6; Apps { menu: menu_.item } visible: Windows.groups.length > 0; QtObject { id: menu_; readonly property var item: menu } }
        }

        Row {
            id: right
            readonly property real wanted: pill.x + pill.width + Theme.gap
            x: Math.min(parent.width - Theme.gap - width, wanted)
            anchors.bottom: left.bottom
            spacing: Theme.gap
            opacity: Math.max(0, Math.min(1, 1 - (wanted - x) / 60))
            visible: opacity > 0
            Island { inset: 8; Tray { window: win } visible: tray_.count > 0; QtObject { id: tray_; readonly property int count: SystemTrayCount.count } }
            Island {
                id: stats
                Component.onCompleted: Stats.watchers++
                Component.onDestruction: Stats.watchers--
                Repeater {
                    model: [{ icon: "cpu", key: "cpu" }, { icon: "memory-stick", key: "memory" }]
                    Row {
                        required property var modelData
                        readonly property real v: Stats[modelData.key]
                        height: stats.height; spacing: 6
                        Icon { name: modelData.icon; size: 15; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                        Txt { width: 36; height: parent.height; text: Math.round(parent.v * 100) + "%"; strong: true; font.pixelSize: Theme.small
                              color: parent.v > .9 ? Theme.bad : Theme.text }
                    }
                }
            }
            Pressable {
                id: status
                width: statusGlass.width; height: Theme.island; radius: height / 2
                hover: "transparent"
                label: "Quick settings"
                tip: [Net.icon === "ethernet-port" ? "Cable" : "Wi-Fi: " + Net.status, Audio.muted ? "Muted" : "Volume " + Math.round(Audio.volume * 100) + "%", Power.present ? Power.remaining : ""].filter(x => x).join("  ·  ")
                onClicked: Ui.toggle("quick", win.name)
                area.onWheel: w => Audio.set(Audio.volume + (w.angleDelta.y > 0 ? .05 : -.05))
                Island {
                    id: statusGlass
                    spacing: 10
                    Icon { name: Net.icon; size: 16; anchors.verticalCenter: parent.verticalCenter }
                    Icon { visible: Blue.on; name: Blue.icon; size: 16; anchors.verticalCenter: parent.verticalCenter }
                    Icon { name: Audio.icon; size: 16; anchors.verticalCenter: parent.verticalCenter }
                    Row {
                        visible: Power.present; height: parent.height; spacing: 5
                        Icon { name: Power.icon; size: 17; color: Power.low ? Theme.bad : Power.charging ? Theme.good : Theme.text; anchors.verticalCenter: parent.verticalCenter }
                        Txt { height: parent.height; text: Math.round(Power.level * 100) + "%"; strong: true; font.pixelSize: Theme.small }
                    }
                }
            }
            Pressable {
                width: clock.width; height: Theme.island; radius: height / 2
                hover: "transparent"
                label: Clock.time + ", " + Clock.day
                tip: Qt.formatDate(Clock.now, "dddd, d MMMM yyyy")
                onClicked: Ui.toggle("home", win.name)
                Island {
                    id: clock
                    Txt { height: parent.height; text: Clock.time; strong: true }
                    Txt { height: parent.height; text: Clock.day; color: Theme.dim; font.pixelSize: Theme.small }
                }
            }
        }

        Pop {
            id: quick
            open: Ui.isOpen("quick", win.name)
            // Grows from the status island, and stays on screen.
            readonly property real owner: right.x + status.x + status.width / 2
            x: Math.max(Theme.gap, Math.min(root.width - width - Theme.gap, owner - width / 2))
            originX: owner - x
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.pill + Theme.gap * 2
            sourceComponent: Quick {}
        }

        Glass {   // words above what the mouse rests on
            id: tip
            readonly property Item owner: Tips.item
            readonly property bool mine: Tips.shown && !win.busy && owner !== null && owner.QsWindow.window === win
            property string words
            property real middle
            onMineChanged: if (mine) follow()
            onOwnerChanged: if (mine) follow()
            function follow() { words = owner.tip; middle = owner.mapToItem(root, owner.width / 2, 0).x; }
            x: Math.max(Theme.gap, Math.min(root.width - width - Theme.gap, middle - width / 2))
            anchors { bottom: parent.bottom; bottomMargin: Theme.pill + Theme.gap * 2 }
            width: Math.min(420, says.implicitWidth + 24); height: 30; radius: 11
            visible: opacity > 0; opacity: mine ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: tip.mine ? 120 : 80 } }
            Txt { id: says; anchors.centerIn: parent; width: Math.min(implicitWidth, 396); text: tip.words; font.pixelSize: Theme.small }
        }

        Pill {
            id: pill
            screen: win.name
            room: root.width - 2 * (Math.max(left.width, right.width) + Theme.gap * 2)
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.gap }
        }
        Popup { id: menu; above: true }
    }
}
