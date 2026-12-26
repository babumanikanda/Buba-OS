import QtQuick
import QtQuick.Shapes
import qs.theme

// Small ring, value 0..1.
Shape {
    id: root
    property real value: 0
    property real size: 16
    property color color: value > .9 ? Theme.bad : value > .75 ? Theme.warn : Theme.text
    width: size; height: size
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeColor: Theme.track; strokeWidth: 2.5; fillColor: "transparent"
        PathAngleArc { centerX: root.size / 2; centerY: root.size / 2; radiusX: root.size / 2 - 1.5; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
    }
    ShapePath {
        strokeColor: root.color; strokeWidth: 2.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: root.size / 2; centerY: root.size / 2; radiusX: root.size / 2 - 1.5; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * Math.max(0.01, Math.min(1, root.value)) }
    }
}
