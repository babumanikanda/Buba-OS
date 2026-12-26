import QtQuick
import qs.theme
import "Spring.js" as Solver

// A value that chases `to` like a real spring. Interrupting it keeps its velocity,
// which QML's own SpringAnimation (different units) and Behavior cannot promise together.
QtObject {
    id: root

    property real to: 0
    property string up: "panel"      // used when growing
    property string down: "retreat"  // used when shrinking; never bounces
    property real epsilon: 0.05
    readonly property bool moving: ticker.running

    property real value: 0
    property real velocity: 0
    property string kind: up
    property bool ready: false

    function jump() { ticker.stop(); velocity = 0; value = to; }

    onToChanged: {
        if (!ready || Theme.reducedMotion) { jump(); return; }
        kind = to >= value ? up : down;
        if (Math.abs(to - value) > epsilon) ticker.start();
    }
    Component.onCompleted: { jump(); ready = true; }

    property FrameAnimation ticker: FrameAnimation {
        onTriggered: {
            const s = Solver.step(root.value, root.velocity, root.to, root.kind, Theme.calm, frameTime);
            if (Math.abs(root.to - s.value) < root.epsilon && Math.abs(s.velocity) < root.epsilon * 20) root.jump();
            else { root.velocity = s.velocity; root.value = s.value; }
        }
    }
}
