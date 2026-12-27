import QtQuick
import qs.theme

// A card with a small heading above it, as used on the pages of Settings.
Column {
    id: root
    property string title
    property string note
    default property alias items: inside.data
    width: parent?.width ?? 400
    spacing: 8
    Txt { visible: root.title; leftPadding: 4; text: root.title; strong: true; font.pixelSize: Theme.small; color: Theme.dim }
    Rectangle {
        width: parent.width; height: inside.implicitHeight + 12
        radius: Theme.rCard; color: Theme.sheetCard
        Column { id: inside; x: 6; y: 6; width: parent.width - 12; spacing: 2 }
    }
    Txt { visible: root.note; width: parent.width - 8; leftPadding: 4; text: root.note; font.pixelSize: Theme.small; color: Theme.dim; wrapMode: Text.Wrap }
}
