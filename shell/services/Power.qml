pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.theme

Singleton {
    id: root
    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property bool present: battery?.ready && battery.isPresent && battery.type === UPowerDeviceType.Battery
    readonly property real level: battery?.percentage ?? 0     // 0..1
    readonly property bool charging: present && !UPower.onBattery
    readonly property bool low: present && !charging && level * 100 <= Config.lowBattery
    readonly property bool critical: present && !charging && level * 100 <= Config.criticalBattery
    readonly property string icon: charging ? "battery-charging" : low ? "battery-warning" : level > .7 ? "battery-full" : level > .35 ? "battery-medium" : "battery-low"
    readonly property string remaining: {
        const s = charging ? battery?.timeToFull : battery?.timeToEmpty;
        if (!s) return charging ? "Plugged in" : "On battery";
        return Math.floor(s / 3600) + " h " + Math.floor(s % 3600 / 60) + " min " + (charging ? "to full" : "left");
    }
    readonly property int profile: PowerProfiles.profile
    readonly property bool fast: PowerProfiles.hasPerformanceProfile
    // The desktop then draws less: see `saving` in hypr/buba.lua and Stats.qml.
    readonly property bool saving: Config.saveOnBattery && present && !charging || profile === PowerProfile.PowerSaver
    function setProfile(p) { PowerProfiles.profile = p; }
}
