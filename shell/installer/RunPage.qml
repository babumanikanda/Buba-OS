import QtQuick
import Quickshell
import qs.theme
import qs.kit

Page {
    id: page
    readonly property string code: "insmod part_gpt\ninsmod part_msdos\ninsmod ext2\nsearch --no-floppy --set=root --label BUBA_ROOT\nconfigfile /boot/grub/grub.cfg"
    property bool copied: false

    // --- while it runs
    Column {
        visible: Job.phase === "running"
        width: parent.width; spacing: 12
        Item {
            width: parent.width; height: 40
            Txt { x: 4; height: 40; text: Job.percent < 0 ? "" : Job.percent + "%"; font.pixelSize: Theme.hero; strong: true }
            Txt { anchors { right: parent.right; rightMargin: 4 } height: 40; color: Theme.dim; verticalAlignment: Text.AlignBottom; bottomPadding: 5
                  text: Job.percent > 96 ? "The last small files take a while" : Job.minutes > 0 ? "About " + Job.minutes + (Job.minutes === 1 ? " minute" : " minutes") + " for this step" : "" }
        }
        Rectangle {
            width: parent.width; height: 10; radius: 5; color: Theme.track
            Rectangle { height: 10; radius: 5; color: Theme.accent; width: Math.max(10, parent.width * Math.max(0, Job.percent) / 100); visible: Job.percent >= 0; Behavior on width { enabled: !Theme.reducedMotion; NumberAnimation { duration: 600 } } }
        }
    }
    Group {
        visible: Job.phase !== "done"
        note: Job.phase === "running" ? "Keep the stick in and the charger connected. You can use the other programs meanwhile." : ""
        Repeater {
            model: Job.steps
            Item {
                required property var modelData
                required property int index
                readonly property bool now: index === Job.at
                width: parent.width; height: 40
                Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 17
                       name: index < Job.at ? "circle-check" : now && Job.phase === "failed" ? "circle-alert" : "circle"
                       color: index < Job.at ? Theme.good : now ? (Job.phase === "failed" ? Theme.bad : Theme.accent) : Theme.faint }
                Txt { x: 44; height: parent.height; text: modelData[1]; strong: now; color: now || index < Job.at ? Theme.text : Theme.dim }
            }
        }
    }

    // --- when it went wrong
    Group {
        visible: Job.phase === "failed"
        Line { icon: "circle-alert"; title: Job.problem ? "The reason" : "The installer stopped"; sub: Job.problem || "It gave no reason. Your other partitions are as they were." }
        Txt { visible: Job.log.length > 0; x: 44; width: parent.width - 56; bottomPadding: 10; text: Job.log.join("\n"); color: Theme.dim; font.pixelSize: Theme.small; wrapMode: Text.Wrap }
    }
    Btn { visible: Job.phase === "failed"; icon: "refresh-cw"; text: "Start again"; on: true; onClicked: Job.retry() }

    // --- when it is done
    Group {
        visible: Job.phase === "done"
        Line { icon: "circle-check"; title: "Everything is on " + (Job.part?.dev ?? "the partition"); sub: "Windows cannot read this partition and may offer to format it. Always choose Cancel." }
        Line { visible: Job.officeFailed; icon: "circle-alert"; title: "LibreOffice could not be downloaded"; sub: "Get it later in the new system: press Super and type \"Get LibreOffice\"." }
    }
    Group {
        visible: Job.phase === "done"
        title: "One step is left: add it to the Grub2Win menu"
        note: "Take a photo of these lines, or open the README on GitHub in Windows. It has the same lines."
        Repeater {
            model: ["Start Windows and open Grub2Win", "Open Manage Boot Menu and add an entry with your own custom code", "Put in these lines, save, and restart"]
            Item {
                required property string modelData
                required property int index
                width: parent.width; height: 38
                Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; radius: 12; color: Theme.track; Txt { anchors.centerIn: parent; text: index + 1; strong: true; font.pixelSize: Theme.small } }
                Txt { x: 46; width: parent.width - 58; height: parent.height; text: modelData }
            }
        }
        Rectangle {
            x: 8; width: parent.width - 16; height: lines.implicitHeight + 24; radius: Theme.rButton; color: Theme.track
            Txt { id: lines; x: 14; y: 12; text: page.code; font.family: "JetBrains Mono"; font.pixelSize: 14; lineHeight: 1.3; elide: Text.ElideNone }
            Btn { anchors { right: parent.right; top: parent.top; margins: 6 } icon: page.copied ? "check" : "copy"; text: page.copied ? "Copied" : "Copy"; onClicked: { Quickshell.execDetached(["wl-copy", page.code]); page.copied = true; } }
        }
        Item { width: 1; height: 2 }
    }
    Row {
        visible: Job.phase === "done"
        spacing: 8
        Btn { icon: "rotate-ccw"; text: "Restart now"; on: true; onClicked: Quickshell.execDetached(["systemctl", "reboot"]) }
        Btn { text: "Stay in the live system"; quiet: true; onClicked: Qt.quit() }
    }
}
