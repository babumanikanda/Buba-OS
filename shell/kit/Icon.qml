import QtQuick
import qs.theme
import "Icons.js" as Icons

// Lucide line icons, tinted by writing the colour into the SVG.
Image {
    property string name
    property color color: Theme.text
    property real size: 18
    width: size; height: size
    sourceSize: Qt.size(size, size)
    source: name in Icons.paths ? "data:image/svg+xml;utf8," + encodeURIComponent(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="rgb('
        + Math.round(color.r * 255) + ',' + Math.round(color.g * 255) + ',' + Math.round(color.b * 255)
        + ')" stroke-opacity="' + color.a.toFixed(3)
        + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' + Icons.paths[name] + '</svg>') : ""
}
