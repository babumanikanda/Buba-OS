pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// Night light is on exactly while hyprsunset runs, so a shell crash can never leave the screen orange.
Singleton {
    id: root
    property bool on: false
    Process { running: root.on; command: ["hyprsunset", "-t", String(Config.nightTemperature)]; onExited: root.on = false }
}
