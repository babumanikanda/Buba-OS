import QtQuick
import qs.theme
import qs.kit

Page {
    id: page
    ready: !!Job.part
    intro: Job.usable || !Job.looked ? "It needs one empty partition of 30 GB or more, next to Windows. Only empty ones can be chosen. Compare the size with Disk Management in Windows before you go on." : ""
    Component.onCompleted: if (!Job.looked) Job.look()

    Group {
        visible: Job.looking
        Line { icon: "search"; title: "Looking at the disks"; sub: "This can take a minute" }
    }
    Group {
        visible: Job.looked && !Job.looking && !Job.usable
        title: "There is no empty partition yet"
        note: "It shows \"holds data (ntfs)\" although it is new? Then Windows formatted it. Delete that volume and make it again."
        Repeater {
            model: ["Start Windows, press Win+X and open Disk Management", "Right-click a drive with free space, choose Shrink Volume and take 30 GB or more (61440 MB is comfortable)",
                "Right-click the new free space, choose New Simple Volume", "Choose \"Do not assign a drive letter\" and \"Do not format this volume\"", "Start this stick again"]
            Item {
                required property string modelData
                required property int index
                width: parent.width; height: Math.max(40, words.implicitHeight + 16)
                Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; radius: 12; color: Theme.track; Txt { anchors.centerIn: parent; text: index + 1; strong: true; font.pixelSize: Theme.small } }
                Txt { id: words; x: 46; width: parent.width - 58; anchors.verticalCenter: parent.verticalCenter; text: modelData; wrapMode: Text.Wrap }
            }
        }
    }
    Repeater {
        model: Job.looking ? [] : Job.disks
        Group {
            id: disk
            required property var modelData
            title: (modelData.model || modelData.name) + ", " + Job.gb(modelData.size)
            Item {     // the disk as a picture, as in Disk Management
                width: parent.width; height: 38
                Rectangle {
                    id: bar
                    x: 8; y: 9; width: parent.width - 16; height: 20; radius: 7; color: Theme.card
                    Repeater {
                        model: disk.modelData.parts
                        Rectangle {
                            required property var modelData
                            x: modelData.start / disk.modelData.size * bar.width
                            width: Math.max(4, modelData.size / disk.modelData.size * bar.width - 2); height: bar.height; radius: Math.min(6, width / 2)
                            color: Job.part?.dev === modelData.dev ? Theme.accent : modelData.state === "no" ? Qt.alpha(Theme.text, .24) : Theme.accentWash
                            border { width: modelData.state === "no" ? 0 : 1; color: Theme.accent }
                        }
                    }
                }
            }
            Repeater {
                model: disk.modelData.parts
                Pressable {
                    id: row
                    required property var modelData
                    readonly property bool on: Job.part?.dev === modelData.dev
                    width: parent.width; height: 50
                    enabled: modelData.state !== "no"
                    base: on ? Theme.accentWash : "transparent"; hover: on ? Theme.accentWash : Theme.card
                    label: Job.gb(modelData.size) + ", " + modelData.dev + ", " + modelData.words
                    Accessible.role: Accessible.RadioButton
                    Accessible.checked: on
                    onClicked: Job.part = modelData
                    Rectangle {
                        x: 12; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9; color: "transparent"
                        border { width: row.on ? 5 : 1.5; color: row.on ? Theme.accent : Theme.dim }
                    }
                    Txt { x: 44; y: 7; text: Job.gb(row.modelData.size); strong: true }
                    Txt { x: 44; y: 26; width: parent.width - 150; font.pixelSize: Theme.small; color: row.modelData.state === "used" || row.modelData.state === "old" ? Theme.warn : Theme.dim
                          text: ({ blank: "Empty, can be used", used: "Can be used, but it is not blank", old: "An older Buba OS, it would be erased" })[row.modelData.state] ?? row.modelData.words[0].toUpperCase() + row.modelData.words.slice(1) }
                    Txt { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: row.modelData.dev; color: Theme.dim; font.pixelSize: Theme.small }
                }
            }
        }
    }
    Txt {
        visible: Job.part?.state === "used"
        width: parent.width; leftPadding: 4; wrapMode: Text.Wrap; color: Theme.warn; font.pixelSize: Theme.small
        text: "Not blank means that old bytes are on it. That is normal on space you just took from another drive. If this partition was there before, do not use it: it can be a locked drive that still holds your files."
    }
    Btn { visible: Job.looked && !Job.looking; icon: "refresh-cw"; text: "Look again"; quiet: true; onClicked: Job.look() }
}
