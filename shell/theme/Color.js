.pragma library
// Pure colour maths. Kept free of QML types so tests/run.sh can run it in node.

function luminance(r, g, b) {
    function f(c) { return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); }
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b);
}

function contrast(a, b) {
    var x = luminance(a[0], a[1], a[2]), y = luminance(b[0], b[1], b[2]);
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

function hslToRgb(h, s, l) {
    function k(n) { return (n + h * 12) % 12; }
    var a = s * Math.min(l, 1 - l);
    function f(n) { return l - a * Math.max(-1, Math.min(k(n) - 3, Math.min(9 - k(n), 1))); }
    return [f(0), f(8), f(4)];
}

// Light accents carry white text: darken in small steps until it reads at 4.5:1.
function lightAccentL(h) {
    var l = 0.55;
    while (l > 0.2 && contrast(hslToRgb(h, 0.70, l), [1, 1, 1]) < 4.5) l -= 0.01;
    return l;
}

// Hue shared by the most colourful swatches. Greys are ignored. Returns -1 if all are grey.
// swatches: [{ h, s, l }] in 0..1
function dominantHue(swatches) {
    var bins = [], i;
    for (i = 0; i < 24; i++) bins.push({ w: 0, x: 0, y: 0 });
    for (i = 0; i < swatches.length; i++) {
        var c = swatches[i];
        var chroma = c.s * (1 - Math.abs(2 * c.l - 1));
        if (c.h < 0 || chroma < 0.08) continue;
        var b = bins[Math.floor(c.h * 24) % 24];
        b.w += chroma;
        b.x += chroma * Math.cos(c.h * 2 * Math.PI);
        b.y += chroma * Math.sin(c.h * 2 * Math.PI);
    }
    var best = null;
    for (i = 0; i < 24; i++) if (bins[i].w > 0 && (!best || bins[i].w > best.w)) best = bins[i];
    if (!best) return -1;
    var a = Math.atan2(best.y, best.x) / (2 * Math.PI);
    return a < 0 ? a + 1 : a;
}
