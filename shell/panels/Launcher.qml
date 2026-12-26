import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.kit
import qs.services
import "../services/Sums.js" as Sums
import "../services/Search.js" as Search

Item {
    id: root
    implicitWidth: 560
    implicitHeight: 432
    property var files: []
    readonly property string query: field.text.trim()
    readonly property var rows: {
        const out = [], sum = Sums.evaluate(query);
        if (sum !== null) out.push({ kind: "sum", icon: "calculator", title: sum, sub: "Enter copies the answer" });
        const apps = DesktopEntries.applications.values
            .map(a => ({ a: a, s: Search.score(query, a.name, a.genericName + " " + a.keywords.join(" ")) }))
            .filter(x => x.s > 0)
            .sort((x, y) => y.s - x.s || x.a.name.localeCompare(y.a.name))
            .slice(0, query ? 12 : 60);
        for (const x of apps) out.push({ kind: "app", app: x.a, file: Quickshell.iconPath(x.a.icon, true), title: x.a.name, sub: x.a.genericName || x.a.comment });
        for (const f of files) out.push({ kind: "file", icon: f.endsWith("/") ? "folder" : "file", path: f, title: f.replace(/\/$/, "").split("/").pop(), sub: f.replace(Config.home, "~") });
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
        else if (r.kind === "file") Quickshell.execDetached(["xdg-open", r.path]);
        else if (r.app.runInTerminal) Quickshell.execDetached([Config.terminal, "-e"].concat(r.app.command));
        else r.app.execute();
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
    ResultList { id: list; anchors { fill: parent; topMargin: 52 } model: root.rows; onChosen: r => root.run(r) }
    Txt { visible: list.count === 0; anchors.centerIn: list; text: "No match"; color: Theme.dim }
}
