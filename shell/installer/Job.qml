pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the window knows, and the one command that installs.
Singleton {
    id: root

    // --- the disks: [{ name, size, model, parts: [{ dev, size, start, state, words, uuid }] }], see partitions() in buba-install.sh
    property var disks: []
    property var part: null
    property bool looked: false
    readonly property alias looking: lister.running
    // Lists hand out copies of these objects, so they are compared by name.
    readonly property var disk: disks.find(d => d.parts.some(p => p.dev === part?.dev)) ?? null
    readonly property bool usable: disks.some(d => d.parts.some(p => p.state !== "no"))
    function look() { part = null; lister.running = true; }
    function gb(bytes) { return bytes < 1073741824 ? Math.round(bytes / 1048576) + " MB" : (bytes / 1073741824).toFixed(1) + " GB"; }     // the way Windows counts
    Process {
        id: lister
        command: ["sudo", "-n", "buba-install", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = [];
                for (const line of text.split("\n")) {
                    const f = line.split("|");
                    if (f.length < 9) continue;
                    let d = found.find(x => x.name === f[0]);
                    if (!d) found.push(d = { name: f[0], size: Number(f[1]), model: f[2].trim(), parts: [] });
                    d.parts.push({ dev: f[3], size: Number(f[4]), start: Number(f[5]), state: f[6], words: f[7], uuid: f[8] });
                }
                // The disk with the free partition first, the stick itself last.
                const can = d => d.parts.some(p => p.state !== "no") ? 0 : 1;
                root.disks = found.sort((a, b) => can(a) - can(b) || a.name.localeCompare(b.name));
                root.looked = true;
            }
        }
    }

    // --- the answers
    property string user: ""
    property string password: ""
    property string again: ""
    property bool office: false
    property bool compared: false
    onPartChanged: compared = false

    // --- the work
    property string phase: "ask"         // ask | running | done | failed
    property string step: ""
    property int percent: -1
    property real began: 0
    property string problem: ""
    property bool officeFailed: false
    property var log: []
    readonly property var steps: [["format", "Prepare the partition"], ["copy", "Copy the system"], ["account", "Create your account"]]
        .concat(office ? [["office", "Download LibreOffice"]] : []).concat([["finish", "Write everything to the disk"]])
    readonly property int at: steps.findIndex(s => s[0] === step)
    readonly property int minutes: percent < 4 ? 0 : Math.ceil((Date.now() - began) / 60000 / percent * (100 - percent))
    function start() {
        phase = "running"; step = "format"; percent = -1; problem = ""; officeFailed = false; log = [];
        worker.running = true;
        worker.write([part.dev, part.uuid, user, password, office ? "yes" : "no"].join("\n") + "\n");
    }
    function retry() { phase = "ask"; look(); }
    Process {
        id: worker
        command: ["sudo", "-n", "buba-install", "run"]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                const [word, ...rest] = line.split(" "), text = rest.join(" ");
                if (word === "@step") { root.step = text; root.percent = -1; root.began = Date.now(); }
                else if (word === "@percent") root.percent = parseInt(text);
                else if (word === "@office") root.officeFailed = true;
                else if (word === "@failed") root.problem = text;
                else if (word === "@done") root.phase = "done";
                else if (line.trim()) root.log = root.log.concat([line]).slice(-8);
            }
        }
        stderr: SplitParser { onRead: line => { if (line.trim()) root.log = root.log.concat([line]).slice(-8); } }
        onExited: { if (root.phase === "running") root.phase = "failed"; root.password = root.again = ""; }
    }
}
