import QtQuick
import qs.theme
import qs.kit
import qs.services

Page {
    id: page
    ready: Job.compared && !!Job.part
    Group {
        Line { icon: "hard-drive"; title: Job.gb(Job.part?.size ?? 0) + " on " + (Job.disk?.model || Job.disk?.name || ""); sub: (Job.part?.dev ?? "") + ", starts at " + Job.gb(Job.part?.start ?? 0) }
        Line { icon: "user"; title: Job.user; sub: "Your account" }
        Line { icon: "file-text"; title: Job.office ? "With LibreOffice" : "Without LibreOffice"; sub: Job.office ? "Stay online until it is done" : "You can get it later" }
    }
    Group {
        visible: Power.present && !Power.charging
        Line { icon: "battery-warning"; title: "Plug in the charger"; sub: "Installing can take half an hour on a hard disk. The battery is at " + Math.round(Power.level * 100) + "%." }
    }
    Group {
        title: "This cannot be undone"
        note: "Windows, your other partitions and the boot loader stay as they are."
        Line { icon: "circle-alert"; title: "Everything on " + (Job.part?.dev ?? "") + " will be erased"; sub: "I compared its size and place with Disk Management in Windows"; toggle: true; on: Job.compared; onToggled: v => Job.compared = v }
    }
}
