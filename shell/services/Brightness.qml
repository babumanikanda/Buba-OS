pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen backlight through brightnessctl. Read once at start, when a panel opens and after each change.
Singleton {
    id: root
    property bool available: false
    property bool known: false     // false until the first read: `value` is only a guess before that
    property real value: 1
    property real wanted: -1
    property real early: 0         // key presses that came before the first read

    function refresh() { reader.running = true; }
    function step(d) { if (known) set(value + d); else early += d; }
    function set(v) {
        value = Math.max(.02, Math.min(1, v));
        wanted = value;
        if (!writer.running) flush();
    }
    function flush() {
        writer.command = ["brightnessctl", "-q", "-c", "backlight", "set", Math.round(wanted * 100) + "%"];
        wanted = -1;
        writer.running = true;
    }
    // While one write runs only the newest wanted value is kept, so a drag never queues up.
    Process { id: writer; onExited: if (root.wanted >= 0) root.flush() }
    Process {
        id: reader
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/,(\d+)%,/);
                root.available = !!m;
                if (m) root.value = Number(m[1]) / 100;
                root.known = true;
                if (m && root.early) root.set(root.value + root.early);
                root.early = 0;
            }
        }
    }
}
