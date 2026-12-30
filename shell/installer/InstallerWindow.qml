import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.kit
import qs.services

AppWindow {
    id: win
    property int page: 0
    property int seen: 0                  // the furthest page so far: the ones before it can be opened again
    readonly property bool asking: Job.phase === "ask"
    readonly property var pages: [
        { file: "Disk", icon: "hard-drive", name: "Where", title: "Where should " + Config.name + " live?" },
        { file: "Account", icon: "user", name: "Your account", title: "Who will use it?" },
        { file: "Extras", icon: "package", name: "LibreOffice", title: "Do you write documents?" },
        { file: "Check", icon: "clipboard-list", name: "Check", title: "One last look" },
        { file: "Run", icon: "download", name: "Install", title: Job.phase === "done" ? Config.name + " is installed" : Job.phase === "failed" ? "It did not work" : "Installing" }
    ]
    title: "Install " + Config.name
    implicitWidth: 860; implicitHeight: 640
    sideWidth: 190

    function go(i) { page = i; seen = Math.max(seen, i); }
    function next() {
        if (!body.item?.ready || namer.running) return;
        if (page === 1) namer.exec(["sudo", "-n", "buba-install", "name", Job.user]);
        else if (page === 3) { Job.start(); go(4); }
        else go(page + 1);
    }
    Process {     // some names belong to the system itself
        id: namer
        stdout: StdioCollector { onStreamFinished: { body.item.problem = text.trim() ? "This name cannot be used: " + text.trim() : ""; if (!text.trim()) win.go(2); } }
    }
    Connections { target: Job; function onPhaseChanged() { if (win.asking) win.page = win.seen = 0; } }

    // Closing the window would stop the installation half way, so it comes back and says so.
    onClosed: {
        if (Job.phase !== "running") { Qt.quit(); return; }
        Qt.callLater(() => { visible = false; visible = true; });      // Super+Q hides it right after this handler
        ask.show({ title: "The installation is still running", text: "If it stops now, the partition holds half a system. It does not harm Windows, but you would have to start again.", buttons: [{ text: "Keep installing", on: true }] });
    }

    sidebar: Column {
        width: parent.width; spacing: 2
        Repeater {
            model: win.pages
            SideItem {
                required property var modelData
                required property int index
                slim: win.narrow; icon: modelData.icon; text: modelData.name; on: win.page === index
                enabled: win.asking ? index <= win.seen && index < 4 : index === 4
                onClicked: win.page = index
                Icon { visible: parent.parent.index < win.page || Job.phase === "done"; name: "check"; size: 14; color: Theme.dim }
            }
        }
    }
    header: Txt { height: parent.height; text: win.pages[win.page].title; font.pixelSize: Theme.title; strong: true; leftPadding: 6 }

    Flickable {
        id: view
        anchors { fill: parent; bottomMargin: foot.visible ? foot.height : 0 }
        contentHeight: body.height + 28; clip: true
        boundsBehavior: Flickable.StopAtBounds
        Loader {
            id: body
            width: Math.min(600, view.width - 36)
            x: Math.max(18, (view.width - width) / 2)
            source: win.pages[win.page].file + "Page.qml"
            onLoaded: view.contentY = 0
        }
        Connections { target: body.item; ignoreUnknownSignals: true; function onAccepted() { win.next(); } }
    }
    Item {
        id: foot
        visible: win.asking
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 62
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        Btn { visible: win.page > 0; anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter } quiet: true; icon: "arrow-left"; text: "Back"; onClicked: win.page-- }
        Btn {
            anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            text: win.page === 3 ? "Erase and install" : "Next"; on: true
            enabled: !!body.item?.ready && !namer.running
            onClicked: win.next()
        }
    }
    Ask { id: ask; parent: win.overlay }
}
