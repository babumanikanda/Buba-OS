// Runs the QML helper scripts in node by removing the QML-only pragma line.
const fs = require("fs"), assert = require("assert"), vm = require("vm");
const load = f => { const c = {}; vm.createContext(c); vm.runInContext(fs.readFileSync("shell/" + f, "utf8").replace(".pragma library", ""), c); return c; };

const color = load("theme/Color.js"), spring = load("theme/Spring.js"), sums = load("services/Sums.js"), search = load("services/Search.js");

// Accent: every hue must carry its text at 4.5:1 in both themes.
const ink = [0x10 / 255, 0x10 / 255, 0x14 / 255];
for (let d = 0; d < 360; d++) {
    const dark = color.contrast(color.hslToRgb(d / 360, .85, .72), ink);
    const light = color.contrast(color.hslToRgb(d / 360, .70, color.lightAccentL(d / 360)), [1, 1, 1]);
    assert(dark >= 4.5, `dark accent at ${d}: ${dark}`);
    assert(light >= 4.5, `light accent at ${d}: ${light}`);
}
// Dim text on the glass itself, over the worst backdrop: black, and white for normal and bright wallpapers.
const over = (fg, a, bg) => fg.map((v, i) => v * a + bg[i] * (1 - a));
const dim = (l, s, tintA, back, white, alpha) => {
    let worst = 99;
    for (let d = 0; d < 360; d++) {
        const bg = over(color.hslToRgb(d / 360, s, l), tintA, back);
        worst = Math.min(worst, color.contrast(over(white ? [1, 1, 1] : [0, 0, 0], alpha, bg), bg));
    }
    return worst;
};
assert(dim(.075, .16, .70, [0, 0, 0], true, .66) >= 4.5);
assert(dim(.075, .16, .80, [1, 1, 1], true, .66) >= 4.5, "dark dim on white wallpaper");
assert(dim(.97, .30, .81, [1, 1, 1], false, .62) >= 4.5);
const lightOnBlack = dim(.97, .30, .81, [0, 0, 0], false, .62);
console.log("light theme, dim text over pure black:", lightOnBlack.toFixed(2));

assert.strictEqual(color.dominantHue([{ h: -1, s: 0, l: .5 }, { h: .3, s: .02, l: .5 }]), -1);
assert(Math.abs(color.dominantHue([{ h: .99, s: .9, l: .5 }, { h: .0, s: 0, l: .2 }, { h: .5, s: .2, l: .5 }]) - .99) < .001);

// Springs: arrive, opening overshoots a little, closing never does, interruption keeps velocity.
const run = (from, to, kind, calm, v = 0) => {
    let s = { value: from, velocity: v }, max = -1e9, min = 1e9;
    for (let i = 0; i < 90; i++) { s = spring.step(s.value, s.velocity, to, kind, calm, 1 / 60); max = Math.max(max, s.value); min = Math.min(min, s.value); }
    return { end: s.value, max, min };
};
const open = run(0, 100, "panel", false);
assert(Math.abs(open.end - 100) < .1 && open.max > 101 && open.max < 104, JSON.stringify(open));
assert(run(100, 0, "retreat", false).min > -.05);
assert(run(0, 100, "panel", true).max < 100.05);
const a = spring.step(50, 300, 0, "retreat", false, 1 / 240);
assert(a.value > 50, "an interrupted spring first keeps going");

for (const [q, r] of [["12*3.5", "42"], ["2^10/4", "256"], ["(1+2)*3", "9"], ["-2^2", "-4"], ["2^-1", "0.5"], ["0.1+0.2", "0.3"], ["sqrt(16)+1", "5"], ["7%4", "3"], ["2*pi", "6.28318530718"], ["1,000*2", "2000"], ["2**10", "1024"], ["10%3", "1"], ["2***3", null], ["5/0", null], ["0/0", null],
    ["42", null], ["1/0", null], ["2+", null], ["c++", null], ["alert(1)", null], ["foot-client", null]]) assert.strictEqual(sums.evaluate(q), r, q);

const plain = load("services/Plain.js").plain;
for (const [t, r] of [["<b>Hi</b> <a href='x'>you</a>", "Hi you"], ["Tom &amp; Jerry &lt;3", "Tom & Jerry <3"], ["if x < 5 and y > 3", "if x < 5 and y > 3"], ["one<br/>two", "one\ntwo"], ["&amp;lt;", "&lt;"],
    ["<img src='a.png' alt='b'/>pic", "pic"], ["<body> tag", "<body> tag"], ["வணக்கம்", "வணக்கம்"], [undefined, ""]]) assert.strictEqual(plain(t), r, t);

const names = ["Firefox", "Files", "Foot", "LibreOffice Calc"];
const best = q => names.slice().sort((x, y) => search.score(q, y, "") - search.score(q, x, ""))[0];
assert.strictEqual(best("foot"), "Foot"); assert.strictEqual(best("calc"), "LibreOffice Calc"); assert.strictEqual(best("fire"), "Firefox");
assert.strictEqual(search.score("zzz", "Files", ""), 0);

// Files: kinds, sizes, dates, order and paths.
const kinds = load("files/Kinds.js");
const plainOf = x => JSON.parse(JSON.stringify(x));
assert.deepStrictEqual(["photo 10.jpg", "Photo 2.jpg", "b", "a10", "a9", ".x"].sort(kinds.natural), [".x", "a9", "a10", "b", "Photo 2.jpg", "photo 10.jpg"]);
for (const [b, r] of [[0, "0 bytes"], [1, "1 byte"], [999, "999 bytes"], [1000, "1.0 kB"], [5242880, "5.2 MB"], [999999, "1.0 MB"], [2.71e9, "2.7 GB"], [5e11, "500 GB"]]) assert.strictEqual(kinds.size(b), r);
const at = new Date(2026, 11, 27, 9, 5).getTime();
for (const [d, r] of [[new Date(2026, 11, 27, 0, 1), "Today, 12:01 am"], [new Date(2026, 11, 26, 23, 59), "Yesterday, 11:59 pm"], [new Date(2026, 2, 1, 13, 0), "1 Mar, 1:00 pm"], [new Date(2025, 11, 31), "31 Dec 2025"]]) assert.strictEqual(kinds.when(d.getTime(), at), r);
const some = [{ name: "b.txt", dir: false, size: 5, time: 3 }, { name: "z", dir: true, size: 0, time: 1 }, { name: "a.png", dir: false, size: 9, time: 2 }];
assert.deepStrictEqual(plainOf(kinds.sort(some, "name", false)).map(x => x.name), ["z", "a.png", "b.txt"]);
assert.deepStrictEqual(plainOf(kinds.sort(some, "size", true)).map(x => x.name), ["z", "b.txt", "a.png"], "folders stay first");
assert.deepStrictEqual(plainOf(kinds.crumbs("/home/u/a b", "/home/u")), [{ name: "Home", path: "/home/u" }, { name: "a b", path: "/home/u/a b" }]);
assert.deepStrictEqual(plainOf(kinds.crumbs("/", "/home/u")), [{ name: "Computer", path: "/" }]);
assert.deepStrictEqual(plainOf(kinds.crumbs("/home/user2", "/home/u")).length, 3, "a name that only starts like the home folder");
assert.deepStrictEqual(plainOf(kinds.crumbs("/run/media/u/PEN/a", "/home/u", [{ name: "PEN", path: "/run/media/u/PEN" }, { name: "x", path: "" }])), [{ name: "PEN", path: "/run/media/u/PEN" }, { name: "a", path: "/run/media/u/PEN/a" }]);
const odd = "/home/u/100% ok/ஒன்று #1?.txt";
assert.deepStrictEqual(plainOf(kinds.fromUris(kinds.uri(odd) + "\r\nhttps://x.y/\r\nfile:///tmp/dir/\r\n")), [odd, "/tmp/dir"]);
assert.strictEqual(kinds.parent("/a"), "/"); assert.strictEqual(kinds.parent("/a/b/"), "/a"); assert.strictEqual(kinds.stem("x.tar.gz"), "x"); assert.strictEqual(kinds.stem(".bashrc"), ".bashrc");
for (const [n, bad] of [["ok.txt", false], ["", true], ["a/b", true], ["..", true], ["there", true], ["அ".repeat(100), true]]) assert.strictEqual(kinds.nameProblem(n, ["there"]) !== "", bad, n);

// The shortcuts that Settings and the welcome panel show must exist in the compositor config.
const keys = load("settings/Keys.js"), lua = fs.readFileSync("hypr/buba.lua", "utf8");
const bound = new Set([...lua.matchAll(/hl\.bind\("([^"]+)"/g)].map(m => m[1].toUpperCase()));
const words = { ENTER: "RETURN", ESC: "ESCAPE" };
for (const g of keys.groups) for (const [k] of g.keys) {
    if (/[←…]/.test(k)) continue;                                // arrows and numbers are bound in loops
    const want = k === "Super" ? "SUPER + SUPER_L" : k.toUpperCase().split(" ").map(x => words[x] ?? x).join(" + ");
    assert(bound.has(want), `no key ${want} in buba.lua`);
}
const pages = load("settings/Pages.js").pages;
for (const p of pages) assert(fs.existsSync(`shell/settings/${p.id[0].toUpperCase() + p.id.slice(1)}Page.qml`), p.id);

// Every icon that a QML file names has to be in the icon file, or nothing is drawn.
const have = load("kit/Icons.js").paths;
const walk = d => fs.readdirSync(d, { withFileTypes: true }).flatMap(e => e.isDirectory() ? walk(d + "/" + e.name) : /\.(qml|js)$/.test(e.name) && e.name !== "Icons.js" ? [d + "/" + e.name] : []);
for (const f of walk("shell")) for (const m of fs.readFileSync(f, "utf8").matchAll(/(?:icon|glyph|name): "([a-z][a-z0-9-]+)"/g))
    if (!f.endsWith("Kinds.js") && !["foot"].includes(m[1])) assert(m[1] in have, `${f}: no icon ${m[1]}`);
console.log("logic ok");
