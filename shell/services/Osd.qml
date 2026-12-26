pragma Singleton
import QtQuick
import Quickshell

// Short messages in the pill after a volume or brightness key.
Singleton {
    id: root
    property string icon: ""
    property string text: ""
    property real value: -1       // below zero: text only
    readonly property bool active: hide.running
    function show(i, v, t) { icon = i; value = v; text = t ?? ""; hide.restart(); }
    Timer { id: hide; interval: 1600 }
}
