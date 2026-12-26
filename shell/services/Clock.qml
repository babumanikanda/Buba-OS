pragma Singleton
import QtQuick
import Quickshell
import qs.theme

Singleton {
    readonly property date now: clock.date
    readonly property string time: Qt.formatTime(now, Config.hour24 ? "HH:mm" : "h:mm AP")
    readonly property string day: Qt.formatDate(now, "ddd d MMM")
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
