pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Runs `buba-fs`, one long job after the other, and keeps the files that were copied or cut.
Singleton {
    id: root
    property var queue: []            // [{ args, text, done }]
    property var now: null
    property int percent: 0
    property string file: ""
    property string error: ""
    property var made: []             // paths that the last job created
    readonly property bool busy: now !== null
    signal finished(var paths)

    property var held: []             // copied or cut paths
    property bool cut: false

    function run(text, args, done) { queue = queue.concat([{ text: text, args: args, done: done }]); next(); }
    function next() {
        if (now || !queue.length) return;
        now = queue[0];
        queue = queue.slice(1);
        percent = 0; file = ""; made = [];
        worker.command = ["buba-fs"].concat(now.args);
        worker.running = true;
    }
    function stop() { queue = []; worker.signal(15); }
    function hold(paths, isCut) {
        held = paths; cut = isCut;
        // Other programs get them as a list of addresses, so a file can also be pasted into a mail or a chat.
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\r\\n" "$@" | wl-copy --type text/uri-list', "sh"].concat(paths.map(p => "file://" + p.split("/").map(encodeURIComponent).join("/"))));
    }
    Process {
        id: worker
        stdout: SplitParser {
            onRead: line => {
                const t = line.slice(2);
                if (line[0] === "P") { root.percent = parseInt(t); root.file = t.replace(/^\d+ /, ""); }
                else if (line[0] === "N") root.made.push(t);
                else if (line[0] === "E") { root.error = t; clear.restart(); }
            }
        }
        onExited: {
            const j = root.now, paths = root.made;
            root.now = null;
            if (j?.done) j.done(paths);
            root.finished(paths);
            root.next();
        }
    }
    Timer { id: clear; interval: 7000; onTriggered: root.error = "" }
}
