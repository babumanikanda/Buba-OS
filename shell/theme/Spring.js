.pragma library
// Named springs, mass 1. z is the damping ratio, w the angular frequency in rad/s.
var kinds = {
    panel:    { w: 15, z: 0.78 },
    retreat:  { w: 19, z: 1.00 },
    follow:   { w: 22, z: 0.82 },
    feedback: { w: 32, z: 1.00 }
};

// Advance one spring by dt seconds. Fixed sub-steps keep it stable when frames are late.
function step(value, velocity, to, kind, calm, dt) {
    var s = kinds[kind], z = calm ? 1 : s.z;
    var left = Math.min(dt, 0.1);
    while (left > 0) {
        var h = Math.min(left, 1 / 480);
        velocity += (s.w * s.w * (to - value) - 2 * z * s.w * velocity) * h;
        value += velocity * h;
        left -= h;
    }
    return { value: value, velocity: velocity };
}
