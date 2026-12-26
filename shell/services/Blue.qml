pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var devices: (adapter?.devices.values ?? []).filter(d => d.name && (d.paired || d.name !== d.address.replace(/:/g, "-")))
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
    readonly property var connected: devices.find(d => d.connected) ?? null
    readonly property string icon: !on ? "bluetooth-off" : connected ? "bluetooth-connected" : "bluetooth"
    readonly property string status: !adapter ? "No adapter" : !on ? "Off" : connected ? connected.name : "On"
    property var joining: null     // new device: pair, trust, then connect
    property string error: ""
    function toggle() { if (adapter) adapter.enabled = !adapter.enabled; }
    function choose(d) {
        error = "";
        if (d.connected) d.disconnect();
        else if (d.paired) d.connect();
        else { joining = d; d.pair(); }
    }
    Connections {
        target: root.joining
        // Without trust a headset cannot come back by itself after it was switched off.
        function onPairedChanged() { const d = root.joining; if (d?.paired) { root.joining = null; d.trusted = true; d.connect(); } }
        function onPairingChanged() {
            const d = root.joining;
            if (!d || d.pairing || d.paired) return;
            root.error = "Could not pair with " + d.name + ". Put it in pairing mode and try again.";
            root.joining = null;
        }
    }
    function scan(v) { if (adapter && on) adapter.discovering = v; }
}
