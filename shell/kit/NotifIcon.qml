import QtQuick
import qs.theme
import qs.services

Rectangle {
    id: root
    property var notif
    property real size: 34
    readonly property string file: notif ? Notifs.imageOf(notif) : ""
    width: size; height: size; radius: 10
    color: Theme.track
    Image { visible: root.file; anchors { fill: parent; margins: 5 } source: root.file; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectFit }
    Icon { visible: !root.file; anchors.centerIn: parent; name: "bell"; size: root.size * .5 }
}
