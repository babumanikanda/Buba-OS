pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root
    readonly property bool available: Networking.backend !== NetworkBackendType.None
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property var active: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property var networks: (wifi?.networks.values ?? []).filter(n => n.name)
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
    readonly property string wifiIcon: active ? strengthIcon(active.signalStrength) : wifiOn && wifi ? "wifi-zero" : "wifi-off"
    readonly property string icon: !active && wired ? "ethernet-port" : wifiIcon   // for the bar
    readonly property string status: active ? active.name : !wifi ? "No adapter" : wifiOn ? "Not connected" : "Off"

    function strengthIcon(s) { return s > .66 ? "wifi" : s > .33 ? "wifi-high" : s > .1 ? "wifi-low" : "wifi-zero"; }
    function toggle() { Networking.wifiEnabled = !Networking.wifiEnabled; }
    function scan(on) { if (wifi) wifi.scannerEnabled = on; }
    function isOpen(n) { return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe; }
    function needsPassword(n) { return !n.known && !isOpen(n); }
    function isEnterprise(n) { return [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192].includes(n.security); }
}
