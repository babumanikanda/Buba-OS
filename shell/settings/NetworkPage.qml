import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services
import qs.panels

Page {
    id: page
    Group {
        Line { icon: Net.wifiIcon; title: "Wi-Fi"; sub: Net.status; enabled: !!Net.wifi; toggle: true; on: Net.wifiOn && !!Net.wifi; onToggled: Net.toggle() }
        Line { visible: !!Net.wired; icon: "ethernet-port"; title: "Cable"; sub: "Connected" }
    }
    Group {
        title: "Networks"
        visible: Net.wifiOn && !!Net.wifi
        WifiList { width: parent.width; tall: 2000 }
    }
    Group { Line { icon: "network"; title: "All connections"; sub: "Fixed addresses, VPN and saved passwords"; go: true; onClicked: Quickshell.execDetached(["nm-connection-editor"]) } }
}
