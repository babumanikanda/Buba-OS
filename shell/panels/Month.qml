import QtQuick
import qs.theme
import qs.kit
import qs.services

Card {
    id: root
    property int shift: 0
    readonly property date first: new Date(Clock.now.getFullYear(), Clock.now.getMonth() + shift, 1)
    readonly property int lead: (first.getDay() - Qt.locale().firstDayOfWeek % 7 + 7) % 7
    readonly property real cell: (width - 20) / 7
    Txt { x: 14; y: 12; text: Qt.formatDate(root.first, "MMMM yyyy"); strong: true }
    Row {
        anchors { right: parent.right; rightMargin: 8 }
        y: 5
        Btn { visible: root.shift !== 0; quiet: true; implicitHeight: 28; text: "Today"; font_: 12; onClicked: root.shift = 0 }
        Btn { quiet: true; implicitHeight: 28; implicitWidth: 28; icon: "chevron-left"; label: "Previous month"; onClicked: root.shift-- }
        Btn { quiet: true; implicitHeight: 28; implicitWidth: 28; icon: "chevron-right"; label: "Next month"; onClicked: root.shift++ }
    }
    Grid {
        x: 10; y: 40; columns: 7
        Repeater {
            model: 7
            Txt { required property int index; width: root.cell; height: 24; horizontalAlignment: Text.AlignHCenter; color: Theme.dim; font.pixelSize: 11
                  text: Qt.locale().dayName((Qt.locale().firstDayOfWeek + index) % 7, Locale.ShortFormat).slice(0, 2) }
        }
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), index - root.lead + 1)
                readonly property bool here: day.getMonth() === root.first.getMonth()
                readonly property bool today: day.toDateString() === Clock.now.toDateString()
                width: root.cell; height: 30
                Rectangle { visible: today; anchors.centerIn: parent; width: 28; height: 28; radius: 14; color: Theme.accent }
                Txt { anchors.centerIn: parent; text: day.getDate(); strong: today; font.pixelSize: Theme.small; color: today ? Theme.accentInk : here ? Theme.text : Theme.faint }
            }
        }
    }
}
