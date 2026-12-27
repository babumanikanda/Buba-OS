import QtQuick
import qs.theme
import qs.kit
import qs.services
import qs.panels

Page {
    Group { Line { icon: Blue.icon; title: "Bluetooth"; sub: Blue.status; enabled: !!Blue.adapter; toggle: true; on: Blue.on; onToggled: Blue.toggle() } }
    Group { title: "Devices"; note: "Press a new device to pair it. Put headphones in pairing mode first."; BlueList { width: parent.width; tall: 2000 } }
}
