.pragma library
// Simple sums for the launcher: + - * / % ^ ** ( ) and pi, sqrt. A small parser, never eval().

function evaluate(src) {
    var s = src.replace(/\s+/g, "").replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, "").replace(/\*\*/g, "^");
    if (!/\d|pi/.test(s) || !/[-+*\/%^(]/.test(s)) return null;
    var i = 0;
    function fail() { throw new Error("syntax"); }
    function sum() {
        var v = product();
        while (s[i] === "+" || s[i] === "-") v = s[i++] === "+" ? v + product() : v - product();
        return v;
    }
    function product() {
        var v = unary();
        while (s[i] === "*" || s[i] === "/" || s[i] === "%") {
            var op = s[i++], r = unary();
            v = op === "*" ? v * r : op === "/" ? v / r : v % r;
        }
        return v;
    }
    function unary() {
        if (s[i] === "-") { i++; return -unary(); }
        if (s[i] === "+") { i++; return unary(); }
        return power();
    }
    function power() {
        var v = atom();
        if (s[i] === "^") { i++; return Math.pow(v, unary()); }
        return v;
    }
    function atom() {
        if (s[i] === "(") { i++; var v = sum(); if (s[i++] !== ")") fail(); return v; }
        if (s.substr(i, 2) === "pi") { i += 2; return Math.PI; }
        if (s.substr(i, 5) === "sqrt(") { i += 5; var q = sum(); if (s[i++] !== ")") fail(); return Math.sqrt(q); }
        var m = /^(\d+\.?\d*|\.\d+)/.exec(s.slice(i));
        if (!m) fail();
        i += m[0].length;
        return parseFloat(m[0]);
    }
    try {
        var out = sum();
        if (i !== s.length || !isFinite(out)) return null;
        return String(parseFloat(out.toPrecision(12)));
    } catch (e) { return null; }
}
