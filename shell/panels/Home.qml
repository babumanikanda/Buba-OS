import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.theme
import qs.kit
import qs.services

Item {
    id: root
    implicitWidth: 616
    implicitHeight: 540
    readonly property int half: 302

    Row {
        id: head
        spacing: 12
        Txt { text: Clock.time; font.pixelSize: Theme.hero; strong: true }
        Txt { text: Qt.formatDate(Clock.now, "dddd, d MMMM"); color: Theme.dim; height: parent.height }
    }
    Row {
        anchors { right: parent.right; verticalCenter: head.verticalCenter }
        spacing: 8
        Btn { icon: Prefs.dnd ? "bell-off" : "bell"; on: Prefs.dnd; label: "Do not disturb"; onClicked: Prefs.dnd = !Prefs.dnd }
        Btn { icon: "power"; label: "Power menu"; onClicked: Ui.panel = "power" }
    }

    Column {
        id: leftCol
        anchors { top: head.bottom; topMargin: 14 }
        width: root.half; spacing: 12

        Card {   // player
            id: playerCard
            readonly property MprisPlayer p: Media.player
            width: parent.width; height: 116
            Rectangle {
                id: art
                x: 12; y: 12; width: 60; height: 60; radius: 10; color: Theme.track; clip: true
                Image { id: cover; anchors.fill: parent; source: playerCard.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(120, 120) }
                Icon { visible: cover.status !== Image.Ready; anchors.centerIn: parent; name: "music"; size: 24; color: Theme.dim }
            }
            Column {
                anchors { left: art.right; leftMargin: 12; right: parent.right; rightMargin: 12; top: art.top; topMargin: 2 }
                spacing: 2
                Txt { width: parent.width; strong: true; text: playerCard.p?.trackTitle || "Nothing playing" }
                Txt { width: parent.width; color: Theme.dim; font.pixelSize: Theme.small; text: playerCard.p ? playerCard.p.trackArtist || playerCard.p.identity : "Start music in any app" }
                Row {
                    x: -6; spacing: 4
                    Btn { quiet: true; implicitHeight: 28; icon: "skip-back"; label: "Previous"; enabled: playerCard.p?.canGoPrevious ?? false; onClicked: playerCard.p.previous() }
                    Btn { implicitHeight: 28; icon: Media.playing ? "pause" : "play"; label: "Play or pause"; on: Media.playing; enabled: playerCard.p?.canTogglePlaying ?? false; onClicked: playerCard.p.togglePlaying() }
                    Btn { quiet: true; implicitHeight: 28; icon: "skip-forward"; label: "Next"; enabled: playerCard.p?.canGoNext ?? false; onClicked: playerCard.p.next() }
                }
            }
            // position has no change event, so it ticks only while this panel is open and music plays
            Timer { running: Media.playing; interval: 1000; repeat: true; onTriggered: playerCard.p.positionChanged() }
            Rectangle {
                x: 12; y: 92; width: parent.width - 24; height: 6; radius: 3; color: Theme.track
                Rectangle { height: 6; radius: 3; color: Theme.accent; width: playerCard.p?.length > 0 ? parent.width * Math.min(1, playerCard.p.position / playerCard.p.length) : 0 }
                MouseArea { anchors { fill: parent; margins: -6 } enabled: playerCard.p?.canSeek ?? false; onClicked: e => playerCard.p.position = Math.max(0, Math.min(1, (e.x - 6) / parent.width)) * playerCard.p.length }
            }
        }

        Card {   // timer
            width: parent.width; height: 54
            Icon { x: 14; name: "timer"; anchors.verticalCenter: parent.verticalCenter; color: Theme.dim }
            Txt { x: 42; anchors.verticalCenter: parent.verticalCenter; text: Countdown.running ? Countdown.text : "Timer"; strong: true }
            Row {
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 6
                Btn { visible: Countdown.running; text: "Stop"; onClicked: Countdown.stop() }
                Repeater {
                    model: Countdown.running ? [] : [5, 15, 25]
                    Btn { required property int modelData; text: modelData + " min"; font_: 12; onClicked: Countdown.start(modelData) }
                }
            }
        }

        Card {   // to-do
            width: parent.width; height: root.implicitHeight - leftCol.y - 116 - 54 - 24
            Txt { x: 14; y: 12; text: "To do"; strong: true }
            Txt { anchors { right: parent.right; rightMargin: 14 } y: 12; color: Theme.dim; font.pixelSize: Theme.small; text: Todo.items.filter(i => !i.done).length + " left" }
            ListView {
                anchors { fill: parent; topMargin: 38; bottomMargin: 56; leftMargin: 8; rightMargin: 8 }
                clip: true; model: Todo.items
                delegate: Pressable {
                    id: todo
                    required property var modelData
                    required property int index
                    width: ListView.view.width; height: 32
                    label: modelData.text
                    onClicked: Todo.toggle(index)
                    Icon { x: 8; size: 16; name: modelData.done ? "circle-check" : "circle"; color: modelData.done ? Theme.accent : Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                    Txt { x: 32; width: parent.width - 66; text: modelData.text; font.strikeout: modelData.done; color: modelData.done ? Theme.dim : Theme.text; anchors.verticalCenter: parent.verticalCenter }
                    Btn { visible: todo.hovered || hovered || activeFocus; anchors { right: parent.right; verticalCenter: parent.verticalCenter } implicitHeight: 28; quiet: true; icon: "x"; iconSize: 14; label: "Remove"; onClicked: Todo.remove(todo.index) }
                }
                Txt { visible: Todo.items.length === 0; anchors.centerIn: parent; text: "Nothing to do"; color: Theme.dim; font.pixelSize: Theme.small }
            }
            Field {
                id: add
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                icon: "plus"; placeholder: "Add a task"
                onAccepted: { Todo.add(text); text = ""; }
            }
        }
    }

    Column {
        anchors { top: leftCol.top; right: parent.right }
        width: root.half; spacing: 12
        Month { width: parent.width; height: 254 }
        Card {
            width: parent.width; height: root.implicitHeight - leftCol.y - 254 - 12
            Txt { x: 14; y: 12; text: "Notifications"; strong: true }
            Btn { visible: Notifs.count > 0; anchors { right: parent.right; rightMargin: 6 } y: 5; implicitHeight: 28; quiet: true; text: "Clear"; onClicked: Notifs.clear() }
            Txt { visible: Notifs.count === 0; anchors.centerIn: parent; text: "All caught up"; color: Theme.dim; font.pixelSize: Theme.small }
            ListView {
                anchors { fill: parent; topMargin: 38; bottomMargin: 8; leftMargin: 8; rightMargin: 8 }
                clip: true; spacing: 2; model: ScriptModel { values: Notifs.list }
                delegate: Pressable {
                    id: row
                    required property var modelData
                    width: ListView.view.width; height: 48
                    label: modelData.summary
                    onClicked: { const a = modelData.actions.find(x => x.identifier === "default"); if (a) { a.invoke(); Ui.close(); } }
                    NotifIcon { id: ni; x: 6; size: 32; notif: row.modelData; anchors.verticalCenter: parent.verticalCenter }
                    Column {
                        anchors { left: ni.right; leftMargin: 10; right: parent.right; rightMargin: 48; verticalCenter: parent.verticalCenter }
                        Txt { width: parent.width; text: row.modelData.summary; strong: true }
                        Txt { width: parent.width; text: row.modelData.body.replace(/<[^>]+>/g, "").replace(/\n/g, " "); color: Theme.dim; font.pixelSize: Theme.small }
                    }
                    Txt { visible: !del.visible; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: Notifs.age(row.modelData); color: Theme.dim; font.pixelSize: Theme.small }
                    Btn { id: del; visible: row.hovered || hovered || activeFocus; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } implicitHeight: 28; quiet: true; icon: "x"; iconSize: 14; label: "Dismiss"; onClicked: row.modelData.dismiss() }
                }
            }
        }
    }
}
