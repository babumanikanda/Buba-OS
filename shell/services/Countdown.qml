pragma Singleton
import QtQuick
import Quickshell

// One countdown timer. It is based on the end time, so it stays right across suspend.
Singleton {
    id: root
    property double endsAt: 0
    property int total: 0
    property int left: 0
    readonly property bool running: endsAt > 0
    readonly property string text: Math.floor(left / 60) + ":" + String(left % 60).padStart(2, "0")
    signal done()

    function start(minutes) { total = minutes * 60; endsAt = Date.now() + total * 1000; tick(); }
    function stop() { endsAt = 0; left = 0; }
    function tick() {
        left = Math.max(0, Math.ceil((endsAt - Date.now()) / 1000));
        if (left === 0) { stop(); done(); }
    }
    Timer { interval: 1000; repeat: true; running: root.running; onTriggered: root.tick() }
    onDone: Quickshell.execDetached(["notify-send", "-a", "Timer", "-u", "critical", "Time is up", Math.round(total / 60) + " minute timer finished"])
}
