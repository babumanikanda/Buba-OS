import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.kit
import qs.services
import qs.panels

// The one pill. Closed, it shows the most relevant thing now. Open, it is the panel itself.
Glass {
    id: root
    required property string screen
    property real room: 360       // free space between the side islands: on a narrow screen a long title must not push them out
    readonly property real most: Math.max(120, Math.min(360, room))      // widest closed pill
    readonly property real words: most - 65 - ((now.value ?? -1) >= 0 ? 119 : 0)   // left for text beside icon and bar
    readonly property var panels: ({ home: homeC, launcher: launcherC, clipboard: clipC, power: powerC, welcome: welcomeC })
    readonly property string mode: Ui.screen === screen && Ui.panel in panels ? Ui.panel : ""
    readonly property bool open: mode !== ""
    readonly property bool toast: !open && Notifs.toast !== null && Ui.focusedScreen === screen
    property string shown: ""     // stays set while the panel shrinks away
    onModeChanged: if (mode) shown = mode

    // `steady` things have one width. The icons beside the pill would otherwise move with every window title.
    readonly property var now: {
        if (Osd.active) return { icon: Osd.icon, text: Osd.text, value: Osd.value };
        if (Power.critical) return { icon: "battery-warning", text: "Battery very low, " + Math.round(Power.level * 100) + "%", tone: Theme.bad };
        if (Countdown.running) return { icon: "timer", text: Countdown.text, value: Countdown.left / Countdown.total };
        if (Power.low) return { icon: "battery-warning", text: "Battery low, " + Math.round(Power.level * 100) + "%", tone: Theme.warn };
        if (Media.playing) return { icon: "music", text: Media.player.trackTitle || Media.player.identity, sub: Media.player.trackArtist };
        const t = ToplevelManager.activeToplevel;
        if (t?.activated && t.title) return { icon: "app-window", text: t.title, steady: true };
        return { icon: "sun-moon", text: Config.name, steady: true };
    }

    width: w.value
    height: h.value
    radius: Math.min(height / 2, Theme.rMain)
    Spring { id: w; to: root.open ? (loader.item?.implicitWidth ?? 440) + Theme.pad * 2 : root.toast ? 420 : Math.max(120, Math.min(root.most, root.now.steady ? 250 : idle.implicitWidth + 40)) }
    Spring { id: h; to: root.open ? (loader.item?.implicitHeight ?? 200) + Theme.pad * 2 : root.toast ? toastRow.implicitHeight + 24 : Theme.pill }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // clicks on bare glass stay here
    Pressable {
        anchors.fill: parent
        visible: !root.open
        radius: root.radius; hover: "transparent"
        label: root.now.text
        onClicked: {
            if (!root.toast) { Ui.toggle("home", root.screen); return; }
            const n = Notifs.toast, main = n.actions.find(a => a.identifier === "default");
            Notifs.hideToast();
            if (main) main.invoke(); else Ui.toggle("home", root.screen);
        }
        onRightClicked: root.toast ? Notifs.toast.dismiss() : Media.player?.togglePlaying()
        area.onWheel: e => { Audio.set(Audio.volume + (e.angleDelta.y > 0 ? .05 : -.05)); Osd.show(Audio.icon, Audio.volume, Math.round(Audio.volume * 100) + "%"); }
    }

    Row {
        id: idle
        anchors.centerIn: parent
        spacing: 9
        visible: opacity > 0
        opacity: root.open || root.toast ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 120 } }
        Icon { name: root.now.icon; size: 16; color: root.now.tone ?? Theme.text; anchors.verticalCenter: parent.verticalCenter }
        Rectangle {
            visible: (root.now.value ?? -1) >= 0
            width: 110; height: 6; radius: 3; color: Theme.track
            anchors.verticalCenter: parent.verticalCenter
            Rectangle { height: 6; radius: 3; width: Math.max(6, parent.width * Math.min(1, root.now.value ?? 0)); color: Theme.accent }
        }
        Txt { id: words; text: root.now.text; strong: true; width: Math.min(implicitWidth, 200, Math.max(30, root.words)); anchors.verticalCenter: parent.verticalCenter }
        Txt { visible: !!root.now.sub && width > 30; text: root.now.sub ?? ""; color: Theme.dim; font.pixelSize: Theme.small; width: Math.min(implicitWidth, 110, Math.max(0, root.words - words.width - 9)); anchors.verticalCenter: parent.verticalCenter }
    }

    Row {
        id: toastRow
        readonly property var n: Notifs.toast ?? last
        property var last: null
        anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 12
        visible: opacity > 0
        opacity: root.toast ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: root.toast ? 150 : 80 } }
        NotifIcon { notif: toastRow.n; anchors.verticalCenter: parent.verticalCenter }
        Column {
            width: 336; spacing: 2
            anchors.verticalCenter: parent.verticalCenter
            Txt { width: parent.width; text: toastRow.n?.summary ?? ""; strong: true }
            Txt { width: parent.width; visible: text; text: Notifs.body(toastRow.n); color: Theme.dim; font.pixelSize: Theme.small; wrapMode: Text.Wrap; maximumLineCount: 2 }
            Row {
                visible: acts.count > 0; spacing: 6; topPadding: 6
                Repeater {
                    id: acts
                    model: Notifs.buttons(toastRow.n)
                    Btn { required property var modelData; implicitHeight: 28; width: Math.min(implicitWidth, 108); clip: true; font_: Theme.small; text: modelData.text; onClicked: { modelData.invoke(); Notifs.hideToast(); } }
                }
            }
        }
    }

    Item {
        anchors.fill: parent; clip: true
        visible: loader.opacity > 0
        Loader {
            id: loader
            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.pad
            focus: true
            active: root.open || opacity > 0
            opacity: root.open ? 1 : 0
            sourceComponent: root.panels[root.shown] ?? null
            Behavior on opacity { NumberAnimation { duration: root.open ? 150 : 80 } }
        }
    }
    Component { id: homeC; Home {} }
    Component { id: launcherC; Launcher {} }
    Component { id: clipC; Clipboard {} }
    Component { id: powerC; PowerMenu {} }
    Component { id: welcomeC; Welcome {} }
}
