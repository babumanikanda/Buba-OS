pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history from cliphist. bin/buba-clip-store keeps password manager entries out of it.
Singleton {
    id: root
    property var entries: []   // [{ line, text, image }]
    function refresh() { lister.running = true; }
    function use(e) { Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "sh", e.line]); }
    function remove(e) { eraser.exec(["sh", "-c", 'printf "%s" "$1" | cliphist delete', "sh", e.line]); }
    function wipe() { eraser.exec(["cliphist", "wipe"]); }
    Process { id: eraser; onExited: root.refresh() }
    Process {
        id: lister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.entries = text.split("\n").filter(l => l).slice(0, 200).map(l => {
                const t = l.slice(l.indexOf("\t") + 1), m = t.match(/^\[\[ binary data (.*) \]\]$/);
                return { line: l, text: m ? "Image, " + m[1] : t.trim(), image: !!m };
            })
        }
    }
}
