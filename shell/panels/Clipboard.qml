import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services

Item {
    id: root
    implicitWidth: 560
    implicitHeight: 432
    readonly property var rows: Clip.entries.filter(e => e.text.toLowerCase().includes(field.text.toLowerCase()))
        .map(e => ({ entry: e, icon: e.image ? "image" : "clipboard-list", title: e.text }))
    Component.onCompleted: Clip.refresh()
    Field {
        id: field
        width: parent.width - 92; implicitHeight: 42
        icon: "clipboard-list"; placeholder: "Search clipboard history"
        Component.onCompleted: input.forceActiveFocus()
        input.Keys.onDownPressed: list.move(1)
        input.Keys.onUpPressed: list.move(-1)
        input.Keys.onDeletePressed: if (list.count) Clip.remove(root.rows[list.currentIndex].entry)
        onAccepted: list.choose()
        onTextChanged: list.currentIndex = 0
    }
    Btn { anchors.right: parent.right; y: 4; text: "Clear"; onClicked: Clip.wipe() }
    ResultList {
        id: list
        anchors { fill: parent; topMargin: 52 }
        model: root.rows; removable: true
        onChosen: r => { Clip.use(r.entry); Ui.close(); }
        onRemoved: r => Clip.remove(r.entry)
    }
    Txt { visible: list.count === 0; anchors.centerIn: list; text: "Clipboard history is empty"; color: Theme.dim }
}
