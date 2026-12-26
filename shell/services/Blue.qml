pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property var devices: (adapter?.devices.values ?? []).filter(d => d.name && (d.paired || d.name !== d.address.replace(/:/g, "-")))
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
    readonly property var connected: devices.find(d => d.connected) ?? null
    readonly property string icon: !on ? "bluetooth-off" : connected ? "bluetooth-connected" : "bluetooth"
    readonly property string status: !adapter ? "No adapter" : !on ? "Off" : connected ? connected.name : "On"
    function toggle() { if (adapter) adapter.enabled = !adapter.enabled; }
    function scan(v) { if (adapter && on) adapter.discovering = v; }
}
