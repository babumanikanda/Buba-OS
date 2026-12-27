import QtQuick
import Quickshell
import qs.theme
import qs.kit
import qs.services
import "Pages.js" as Pages

AppWindow {
    id: win
    property string page: "look"
    readonly property var now: Pages.pages.find(p => p.id === page) ?? Pages.pages[2]
    title: "Settings"
    implicitWidth: 900; implicitHeight: 640
    sideWidth: 216

    sidebar: Flickable {
        anchors.fill: parent
        contentHeight: list.implicitHeight; clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: list
            width: parent.width; spacing: 2
            Repeater {
                model: Pages.pages
                SideItem {
                    required property var modelData
                    slim: win.narrow; icon: modelData.icon; text: modelData.name; on: win.page === modelData.id
                    onClicked: win.page = modelData.id
                }
            }
        }
    }
    header: Txt { height: parent.height; text: win.now.name; font.pixelSize: Theme.title; strong: true; leftPadding: 6 }

    Flickable {
        id: view
        anchors.fill: parent
        contentHeight: body.height + 28; clip: true
        boundsBehavior: Flickable.StopAtBounds
        focus: true
        Keys.onPressed: e => { if (e.modifiers & Qt.ControlModifier && (e.key === Qt.Key_W || e.key === Qt.Key_Q)) win.closed(); }
        Loader {
            id: body
            width: Math.min(640, view.width - 36)
            x: Math.max(18, (view.width - width) / 2)
            source: win.now.id[0].toUpperCase() + win.now.id.slice(1) + "Page.qml"
            onLoaded: view.contentY = 0
            opacity: status === Loader.Ready ? 1 : 0
        }
    }
}
