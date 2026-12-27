import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.kit
import qs.services

Page {
    id: page
    property var screens: []
    function look() { asker.running = true; }
    Component.onCompleted: Brightness.refresh()
    Process { id: asker; running: true; command: ["buba-info", "screens"]; stdout: StdioCollector { onStreamFinished: { try { page.screens = JSON.parse(text); } catch (e) {} } } }
    Timer { id: later; interval: 1500; onTriggered: page.look() }
    Group {
        visible: Brightness.available
        title: "Brightness"
        Item { width: parent.width; height: 50; FatSlider { anchors { fill: parent; margins: 6 } label: "Brightness"; icon: "sun"; value: Brightness.value; onMoved: v => Brightness.set(v) } }
    }
    Group {
        title: "Size of text and buttons"
        note: Config.scale === "auto" ? "Automatic picks a size that fits the built-in screen." : ""
        Item {
            width: parent.width; height: 48
            Segmented {
                anchors { fill: parent; margins: 6 }
                value: String(Config.scale)
                options: [{ value: "auto", text: "Automatic" }, { value: "1", text: "100%" }, { value: "1.25", text: "125%" }, { value: "1.5", text: "150%" }, { value: "1.6", text: "160%" }, { value: "2", text: "200%" }]
                onPicked: v => { Config.scale = v === "auto" ? v : Number(v); later.restart(); }
            }
        }
    }
    Group {
        title: "Night light"
        Line { icon: "sunset"; title: "Warmer colours"; sub: "Easier on the eyes in the evening"; Segmented { width: 260; value: Prefs.night; options: [{ value: "off", text: "Off" }, { value: "evening", text: "7 pm to 6 am" }, { value: "on", text: "On" }]; onPicked: v => Prefs.night = v } }
        Item {
            width: parent.width; height: 50
            FatSlider {   // 6000 K is nearly white, 2500 K is candle light
                id: warm
                property real shown: (6000 - Config.nightTemperature) / 3500
                anchors { fill: parent; margins: 6 }
                label: "Warmth"; icon: "sun"; value: shown
                onMoved: v => { shown = v; save.restart(); }
                Timer { id: save; interval: 250; onTriggered: Config.nightTemperature = Math.round((6000 - warm.shown * 3500) / 100) * 100 }
            }
        }
    }
    Group {
        title: page.screens.length > 1 ? "Screens" : "Screen"
        visible: page.screens.length > 0
        Repeater {
            model: page.screens
            Line { required property var modelData; icon: modelData.name.startsWith("eDP") ? "laptop" : "monitor"; title: modelData.name.startsWith("eDP") ? "Built-in screen" : [modelData.make, modelData.model].filter(x => x).join(" ") || modelData.name
                sub: modelData.width + " × " + modelData.height + ", " + Math.round(modelData.refreshRate) + " Hz, size " + Math.round(modelData.scale * 100) + "%" }
        }
    }
}
