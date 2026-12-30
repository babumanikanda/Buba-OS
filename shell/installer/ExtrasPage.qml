import QtQuick
import Quickshell.Io
import qs.theme
import qs.kit
import qs.services
import qs.panels

Page {
    id: page
    property bool online: false
    ready: !Job.office || online
    intro: "LibreOffice opens and saves Word, Excel and PowerPoint files. It is not on this stick, so it comes from the internet while you install."
    Group {
        note: "You can also get it later: press Super in the new system and type \"Get LibreOffice\"."
        Line { icon: "file-text"; title: "Download LibreOffice too"; sub: "340 MB, and 1.7 GB on the disk"; toggle: true; on: Job.office; onToggled: v => Job.office = v }
    }
    Group {
        visible: Job.office
        Line { icon: page.online ? "circle-check" : "wifi-off"; title: page.online ? "You are online" : "Waiting for the internet"; sub: page.online ? "The download server answers" : Net.wifi ? "Choose your network below" : "Plug in a cable, or connect a phone by USB and share its internet" }
    }
    Group {
        visible: Job.office && !page.online && !!Net.wifi
        title: "Networks"
        Line { visible: !Net.wifiOn; icon: "wifi-off"; title: "Wi-Fi is off"; toggle: true; on: false; onToggled: Net.toggle() }
        Loader { active: parent.parent.visible; width: parent.width; sourceComponent: WifiList { tall: 2000 } }
    }
    Process { id: asker; command: ["sudo", "-n", "buba-install", "online"]; onExited: code => page.online = code === 0 }
    Timer { running: Job.office; interval: page.online ? 15000 : 3000; repeat: true; triggeredOnStart: true; onTriggered: asker.running = true }
}
