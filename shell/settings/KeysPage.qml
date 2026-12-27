import QtQuick
import qs.theme
import qs.kit
import "Keys.js" as Keys

Page {
    Repeater {
        model: Keys.groups
        Group {
            required property var modelData
            title: modelData.title; note: modelData.title === "Find and open" ? "Super is the key with the Windows sign." : ""
            Repeater {
                model: modelData.keys
                Item {
                    required property var modelData
                    width: parent.width; height: 38
                    Txt { x: 12; anchors.verticalCenter: parent.verticalCenter; text: modelData[1] }
                    Row { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 4; Repeater { model: modelData[0].split(" "); KeyCap { required property string modelData; text: modelData } } }
                }
            }
        }
    }
}
