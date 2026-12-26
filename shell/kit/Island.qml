import QtQuick
import qs.theme

// One topic of the bar. Width follows its content on a spring.
Glass {
    id: root
    default property alias items: row.data
    property alias spacing: row.spacing
    property int inset: 14
    radius: height / 2
    height: Theme.island
    width: w.value
    visible: row.implicitWidth > 0
    Spring { id: w; to: row.implicitWidth + root.inset * 2; up: "follow" }
    Row { id: row; anchors.centerIn: parent; height: parent.height; spacing: 8 }
}
