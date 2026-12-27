pragma Singleton
import QtQuick

// The words that appear above something in the bar when the mouse rests on it. Bar.qml draws them.
QtObject {
    id: root
    property Item item: null        // what the mouse is on
    property bool shown: false
    property double left: 0         // when the last one went away: the next one near it comes at once
    function over(i) { item = i; if (shown || Date.now() - left < 400) shown = true; else wait.restart(); }
    function leave(i) { if (item !== i) return; if (shown) left = Date.now(); hide(); }
    function hide() { wait.stop(); shown = false; item = null; }
    property Timer wait: Timer { interval: 500; onTriggered: root.shown = root.item !== null }
}
