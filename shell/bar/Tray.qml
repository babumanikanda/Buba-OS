import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.theme
import qs.kit

Row {
    id: root
    required property var window
    spacing: 2
    height: parent.height
    Repeater {
        model: SystemTray.items
        Pressable {
            id: item
            required property SystemTrayItem modelData
            width: 28; height: 28; radius: 10
            anchors.verticalCenter: parent.verticalCenter
            label: modelData.tooltipTitle || modelData.title
            function menu() { const p = mapToItem(null, 0, 0); modelData.display(root.window, p.x, p.y); }
            onClicked: modelData.onlyMenu ? menu() : modelData.activate()
            onRightClicked: if (modelData.hasMenu) menu()
            Image { anchors.centerIn: parent; width: 18; height: 18; sourceSize: Qt.size(36, 36); source: item.modelData.icon }
        }
    }
}
