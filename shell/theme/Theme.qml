pragma Singleton
import QtQuick
import Quickshell
import "Color.js" as C

// Every colour, size and motion switch in one place.
Singleton {
    id: root
    readonly property bool dark: Prefs.dark
    readonly property bool calm: Prefs.motion !== "full"
    readonly property bool reducedMotion: Config.plain || Prefs.motion === "reduced"
    readonly property bool solid: Config.plain || Prefs.blur === "off"

    // --- hue from the wallpaper
    readonly property string wallpaper: Config.picture(Prefs.wallpaper || Config.wallpaper || "dusk")
    readonly property var swatches: quantizer.colors.map(c => ({ h: c.hslHue, s: c.hslSaturation, l: c.hslLightness }))
    readonly property real hue: { const h = C.dominantHue(swatches); return h < 0 ? 0.70 : h; }
    readonly property bool brightWallpaper: swatches.length > 0 && swatches.reduce((a, c) => a + c.l, 0) / swatches.length > 0.6

    ColorQuantizer { id: quantizer; source: "file://" + root.wallpaper; depth: 4; rescaleSize: 96 }

    function hsl(s, l, a) { return Qt.hsla(hue, s, l, a); }
    function white(a) { return Qt.rgba(1, 1, 1, a); }
    function black(a) { return Qt.rgba(0, 0, 0, a); }

    // --- colour. A bright wallpaper needs more tint for dim text to stay above 4.5:1.
    readonly property color solidFill: dark ? hsl(.10, .09, 1) : hsl(.16, .95, 1)
    readonly property color tintA: solid ? solidFill : dark ? hsl(.16, .075, brightWallpaper ? .80 : .70) : hsl(.30, .97, .81)
    readonly property color tintB: solid ? solidFill : dark ? hsl(.20, .055, brightWallpaper ? .84 : .78) : hsl(.33, .93, .87)
    readonly property color rimA: dark ? white(.16) : white(.70)
    readonly property color rimB: dark ? white(.05) : white(.21)
    readonly property color text: dark ? "#f6f6f8" : "#16161a"
    readonly property color dim: dark ? white(.66) : black(.62)
    readonly property color faint: dark ? white(.42) : black(.44)
    readonly property color card: dark ? white(.065) : white(.46)
    readonly property color track: dark ? white(.12) : black(.08)
    readonly property color raised: dark ? white(.17) : white(.88)
    readonly property color line: dark ? white(.09) : black(.08)
    // Windows of our own: content lies on a sheet that is nearly solid, because lists and forms must stay easy to read.
    readonly property color sheet: dark ? hsl(.12, .105, solid ? 1 : .94) : hsl(.20, .985, solid ? 1 : .95)
    readonly property color sheetCard: dark ? white(.05) : black(.04)
    readonly property color menu: dark ? hsl(.12, .16, 1) : hsl(.20, .99, 1)
    readonly property color accent: dark ? hsl(.85, .72, 1) : hsl(.70, C.lightAccentL(hue), 1)
    readonly property color accentInk: dark ? "#101014" : "#ffffff"
    readonly property color accentWash: Qt.alpha(accent, dark ? .16 : .14)
    readonly property color good: dark ? "#4ade80" : "#15803d"
    readonly property color warn: dark ? "#fbbf24" : "#b45309"
    readonly property color bad: dark ? "#f87171" : "#dc2626"
    readonly property real shadow: dark ? .34 : .16

    // --- size
    readonly property int island: 40
    readonly property int pill: 46
    readonly property int gap: 8
    readonly property int pad: 18
    readonly property int rSmall: 24
    readonly property int rMain: 28
    readonly property int rMenu: 18
    readonly property int rCard: 14
    readonly property int rButton: 12

    // --- type. Tamil falls back to Noto Sans Tamil through fontconfig.
    readonly property string font: Qt.fontFamilies().includes("Inter") ? "Inter" : Qt.application.font.family
    readonly property int body: 13
    readonly property int small: 12
    readonly property int title: 19
    readonly property int hero: 28
}
