import QtQuick
import qs.theme
import qs.kit
import "Kinds.js" as Kinds

// A folder in the accent colour, a small picture for images, or a sheet with the sign of its kind.
Item {
    id: root
    property var file               // { name, path, dir, size }
    property real size: 64
    property string badge           // sign on a folder: Downloads, Music and so on
    readonly property string group: Kinds.group(file?.name ?? "", file?.dir ?? false)
    readonly property bool pictured: group === "image" && file.size < 4e7 && !/\.(raw|cr2|nef|ico|heic|heif)$/i.test(file.name)
    readonly property var hues: ({ image: .92, video: .74, audio: .06, archive: .12, pdf: .0, text: .60, sheet: .40, slides: .07, code: .50, disc: .66, font: .80 })
    readonly property color ink: group in hues ? Qt.hsla(hues[group], Theme.dark ? .75 : .65, Theme.dark ? .74 : .42, 1) : Theme.dim
    width: size; height: size

    function rgb(c) { return "rgb(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + ")"; }
    Image {
        visible: root.group === "folder"
        anchors.fill: parent
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        source: !visible ? "" : "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="'
            + root.rgb(Qt.lighter(Theme.accent, Theme.dark ? 1.06 : 1.35)) + '"/><stop offset="1" stop-color="' + root.rgb(Qt.darker(Theme.accent, Theme.dark ? 1.22 : 1.0))
            + '"/></linearGradient></defs><path d="M6 17a6 6 0 0 1 6-6h12.5a6 6 0 0 1 4.4 1.9l2.7 2.9A4 4 0 0 0 34.500 17H52a6 6 0 0 1 6 6v24H6z" fill="' + root.rgb(Qt.darker(Theme.accent, Theme.dark ? 1.55 : 1.3))
            + '"/><rect x="6" y="22" width="52" height="33" rx="6.500" fill="url(#g)"/></svg>')
        Icon { visible: !!root.badge; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: root.size * .45 } size: root.size * .3; name: root.badge; color: Theme.dark ? "#8c101014" : "#d9ffffff" }
    }
    Rectangle {
        visible: root.group !== "folder" && thumb.status !== Image.Ready
        anchors.centerIn: parent
        width: root.size * (root.size > 40 ? .72 : .86); height: root.size * (root.size > 40 ? .88 : .86)
        radius: root.size > 40 ? 9 : 7
        color: Theme.dark ? Qt.rgba(1, 1, 1, .09) : "#ffffff"
        border { width: 1; color: Theme.line }
        Icon { anchors.centerIn: parent; name: Kinds.icon(root.file?.name ?? "", false); size: root.size * (root.size > 40 ? .38 : .56); color: root.ink }
    }
    Image {
        id: thumb
        visible: status === Image.Ready
        anchors.centerIn: parent
        width: root.size * (root.size > 40 ? 1.12 : .92); height: root.size * .92
        source: root.pictured ? Kinds.uri(root.file.path) : ""
        sourceSize: Qt.size(root.size > 40 ? 192 : 64, 0)
        asynchronous: true
        fillMode: root.size > 40 ? Image.PreserveAspectFit : Image.PreserveAspectCrop
        clip: true
    }
}
