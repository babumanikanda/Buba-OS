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
    // Networks are looked for while a list is open. The adapter can be missing at that moment: a new process, such as Settings,
    // hears of it only a little later, and it comes and goes with USB sticks.
    property int lists: 0
    readonly property bool looking: lists > 0 && wifiOn
    function look() { if (wifi) wifi.scannerEnabled = looking; }
    onLookingChanged: look()
    onWifiChanged: look()
    function isOpen(n) { return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe; }
    function takesPassword(n) { return [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(n.security); }
    // NetworkManager drops a password that breaks the rules without a word, so check it first. "" means fine.
    function passwordProblem(n, p) { return p.length >= (n.security === WifiSecurityType.Sae ? 1 : 8) ? "" : "A Wi-Fi password has at least 8 characters."; }
    function outOfRange(reason) { return reason === ConnectionFailReason.WifiNetworkLost; }
}
