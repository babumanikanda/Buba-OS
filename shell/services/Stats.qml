pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// CPU and memory have no events, so they are polled, and only while `watchers` is above zero.
// A new number makes the bar and the blur behind it draw again. That was all the work of an idle desktop, so a number
// changes only when it is clearly another one, and on battery it is looked at less often.
Singleton {
    id: root
    property int watchers: 0
    property real cpu: 0
    property real memory: 0
    property var last: null

    Timer {
        interval: Math.max(1, Config.statsSeconds) * (Prefs.saving || Config.plain ? 4 : 1) * 1000; repeat: true; triggeredOnStart: true
        running: root.watchers > 0
        onTriggered: { stat.reload(); mem.reload(); }
    }
    function clearly(old, now, step) { return Math.abs(now - old) >= step || (now > .9) !== (old > .9) ? now : old; }
    FileView {
        id: stat; path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const idle = f[3] + f[4], all = f.reduce((a, b) => a + b, 0);
            if (root.last && all > root.last.all) root.cpu = root.clearly(root.cpu, 1 - (idle - root.last.idle) / (all - root.last.all), .05);
            root.last = { idle: idle, all: all };
        }
    }
    FileView {
        id: mem; path: "/proc/meminfo"
        onLoaded: {
            const t = text(), kb = k => Number(t.match(new RegExp(k + ":\\s+(\\d+)"))[1]);
            const total = kb("MemTotal"), used = total - kb("MemAvailable");
            root.memory = root.clearly(root.memory, used / total, .02);
        }
    }
}
