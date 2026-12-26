pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// CPU and memory have no events, so they are polled, and only while `watchers` is above zero.
Singleton {
    id: root
    property int watchers: 0
    property real cpu: 0
    property real memory: 0
    property real memoryGb: 0
    property var last: null

    Timer {
        interval: Math.max(1, Config.statsSeconds) * 1000; repeat: true; triggeredOnStart: true
        running: root.watchers > 0
        onTriggered: { stat.reload(); mem.reload(); }
    }
    FileView {
        id: stat; path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const idle = f[3] + f[4], all = f.reduce((a, b) => a + b, 0);
            if (root.last && all > root.last.all) root.cpu = 1 - (idle - root.last.idle) / (all - root.last.all);
            root.last = { idle: idle, all: all };
        }
    }
    FileView {
        id: mem; path: "/proc/meminfo"
        onLoaded: {
            const t = text(), kb = k => Number(t.match(new RegExp(k + ":\\s+(\\d+)"))[1]);
            const total = kb("MemTotal"), used = total - kb("MemAvailable");
            root.memory = used / total;
            root.memoryGb = used / 1048576;
        }
    }
}
