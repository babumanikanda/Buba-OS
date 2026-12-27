import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.kit

// Choose a program for a file, and make it the usual one if wanted.
Ask {
    id: root
    property var file: null
    property var fit: []               // ids that say they can open it
    property bool always: false
    readonly property var apps: fit.map(i => DesktopEntries.byId(i)).filter(a => a)
        .concat(DesktopEntries.applications.values.filter(a => !fit.includes(a.id)).sort((a, b) => a.name.localeCompare(b.name)))
    function show(f) { file = f; fit = []; always = false; asker.exec(["buba-fs", "apps", f.path]); q = { title: "Open “" + f.name + "” with", buttons: [{ text: "Cancel" }] }; open = true; forceActiveFocus(); }
    function use(a) { if (always) Quickshell.execDetached(["buba-fs", "default", a.id, file.path]); Jobs.run("Opening " + file.name, ["open", a.id, file.path]); close(); }
    Keys.onEscapePressed: close()
    Process { id: asker; stdout: StdioCollector { onStreamFinished: root.fit = text.split("\n").filter(l => l) } }
    extra: [
        ListView {
            id: list
            width: parent.width; height: Math.min(280, contentHeight); clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.apps
            delegate: Pressable {
                required property var modelData
                required property int index
                width: list.width; height: 42; label: modelData.name
                onClicked: root.use(modelData)
                Image { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; sourceSize: Qt.size(52, 52); source: Quickshell.iconPath(modelData.icon, "application-x-executable") }
                Txt { x: 46; width: parent.width - 150; height: parent.height; text: modelData.name; strong: index < root.fit.length }
                Txt { visible: index < root.fit.length; anchors { right: parent.right; rightMargin: 12 } height: parent.height; text: index === 0 ? "Usual" : "Fits"; color: Theme.dim; font.pixelSize: Theme.small }
            }
        },
        Item { width: 1; height: 6 },
        Line { title: "Always use it for this kind of file"; toggle: true; on: root.always; onToggled: v => root.always = v }
    ]
}
