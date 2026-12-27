import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.kit
import qs.services
import "../services/Sums.js" as Sums
import "../services/Search.js" as Search
import "../settings/Pages.js" as Pages

Item {
    id: root
    implicitWidth: 560
    implicitHeight: 446
    property var files: []
    readonly property string query: field.text.trim()
    readonly property var rows: {
        const out = [], sum = Sums.evaluate(query);
        if (sum !== null) out.push({ kind: "sum", icon: "calculator", title: sum, sub: "Enter copies the answer" });
        const apps = DesktopEntries.applications.values
            .map(a => ({ s: Search.score(query, a.name, a.genericName + " " + a.keywords.join(" ")), n: Prefs.launches[a.id] ?? 0,
                row: () => ({ kind: "app", app: a, file: Quickshell.iconPath(a.icon, true), title: a.name, sub: a.genericName || a.comment }), name: a.name }))
            .concat(query.length < 2 ? [] : Pages.pages.map(p => ({ s: Search.score(query, p.name, p.words) + 1, n: 0, name: p.name,
                row: () => ({ kind: "page", icon: p.icon, page: p.id, title: p.name, sub: "Settings" }) })).filter(x => x.s >= 25))
            .filter(x => x.s > 0)
            .sort((x, y) => y.s - x.s || y.n - x.n || x.name.localeCompare(y.name))      // often used ones first
            .slice(0, query ? 14 : 60);
        for (const x of apps) out.push(x.row());
        for (const f of files) out.push({ kind: "file", icon: f.endsWith("/") ? "folder" : "file", path: f, title: f.replace(/\/$/, "").split("/").pop(), sub: f.replace(Config.home, "~") });
        if (query.length > 1 && sum === null) out.push({ kind: "web", icon: "globe", title: "Search the web for “" + query + "”", sub: "Opens the browser" });
        return out;
    }
    onQueryChanged: { list.currentIndex = 0; files = []; finder.running = false; if (query.length > 1) wait.restart(); else wait.stop(); }

    Timer {
        id: wait; interval: 180
        onTriggered: { finder.command = ["buba-find", root.query]; finder.running = true; }
    }
    Process {
        id: finder
        stdout: StdioCollector { onStreamFinished: root.files = text.split("\n").filter(l => l) }
    }

    function run(r) {
        if (!r) return;
        if (r.kind === "sum") Quickshell.clipboardText = r.title;
        else if (r.kind === "file") Quickshell.execDetached(r.path.endsWith("/") ? ["buba", "files", r.path] : ["xdg-open", r.path]);
        else if (r.kind === "page") Quickshell.execDetached(["buba", "settings", r.page]);
        else if (r.kind === "web") Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(query)]);
        else Windows.start(r.app);
        Ui.close();
    }

    Field {
        id: field
        width: parent.width; implicitHeight: 42
        icon: "search"; placeholder: "Apps, files or a sum like 12*3.5"
        Component.onCompleted: input.forceActiveFocus()
        input.Keys.onDownPressed: list.move(1)
        input.Keys.onUpPressed: list.move(-1)
        onAccepted: list.choose()
    }
    Row {   // what the keys do, so that nobody has to guess
        anchors { bottom: parent.bottom; left: parent.left; leftMargin: 4 }
        spacing: 6
        Repeater {
            model: [["↑ ↓", "Choose"], ["Enter", "Open"], ["Esc", "Close"]]
            Row { required property var modelData; spacing: 6; rightPadding: 10; KeyCap { text: modelData[0] } Txt { height: 24; text: modelData[1]; color: Theme.dim; font.pixelSize: Theme.small } }
        }
    }
    ResultList { id: list; anchors { fill: parent; topMargin: 52; bottomMargin: 34 } model: root.rows; onChosen: r => root.run(r) }
    Txt { visible: list.count === 0; anchors.centerIn: list; text: "No match"; color: Theme.dim }
}
