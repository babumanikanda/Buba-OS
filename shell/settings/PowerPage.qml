import QtQuick
import Quickshell.Services.UPower
import qs.theme
import qs.kit
import qs.services

Page {
    id: page
    function minutes(list) { return list.map(m => ({ value: m, text: m === 0 ? "Never" : m + " min" })); }
    Group {
        visible: Power.present
        Line {
            icon: Power.icon; title: Math.round(Power.level * 100) + "%"; sub: Power.remaining
            Rectangle { width: 160; height: 8; radius: 4; color: Theme.track; anchors.verticalCenter: parent.verticalCenter; Rectangle { height: 8; radius: 4; width: Math.max(8, parent.width * Power.level); color: Power.low ? Theme.bad : Power.charging ? Theme.good : Theme.accent } }
        }
    }
    Group {
        title: "Power mode"
        Item {
            width: parent.width; height: 48
            Segmented {
                anchors { fill: parent; margins: 6 }
                value: Power.profile
                options: [{ value: PowerProfile.PowerSaver, text: "Saver", icon: "leaf" }, { value: PowerProfile.Balanced, text: "Balanced", icon: "gauge" }].concat(Power.fast ? [{ value: PowerProfile.Performance, text: "Fast", icon: "zap" }] : [])
                onPicked: v => Power.setProfile(v)
            }
        }
    }
    Group {
        visible: Power.present
        Line { icon: "leaf"; title: "Save power on battery"; sub: "Lighter glass, slower meters, and Saver mode while the battery is low."; toggle: true; on: Config.saveOnBattery; onToggled: v => Config.saveOnBattery = v }
    }
    Group {
        title: "When you are away"
        note: "The screen gets darker one minute before it locks. Sleep after a while only happens on battery."
        Line { icon: "lock"; title: "Lock after"; Segmented { width: 330; value: Config.lockMinutes; options: page.minutes([2, 5, 10, 30, 0]); onPicked: v => Config.lockMinutes = v } }
        Line { icon: "moon-star"; title: "Sleep after"; Segmented { width: 330; value: Config.sleepMinutes; options: page.minutes([10, 15, 30, 60, 0]); onPicked: v => Config.sleepMinutes = v } }
    }
    Group {
        visible: Power.present
        title: "Warn me when the battery is at"
        Item { width: parent.width; height: 48; Segmented { anchors { fill: parent; margins: 6 } value: Config.lowBattery; options: [10, 15, 20, 30].map(v => ({ value: v, text: v + "%" })); onPicked: v => Config.lowBattery = v } }
    }
}
