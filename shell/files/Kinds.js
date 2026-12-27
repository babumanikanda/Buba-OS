.pragma library
// File names to kinds, sizes and dates to words, and the order of a folder. No QML types, so tests/logic.js can run it in node.

var groups = {
    image: ["Picture", "file-image", "png jpg jpeg gif webp bmp svg avif heic heif tif tiff ico raw cr2 nef"],
    video: ["Video", "file-video", "mp4 mkv webm mov avi m4v wmv flv 3gp mpg mpeg ts"],
    audio: ["Music", "file-music", "mp3 flac wav ogg opus m4a aac wma mid amr"],
    archive: ["Archive", "file-archive", "zip 7z rar tar gz bz2 xz zst tgz txz jar deb rpm"],
    disc: ["Disc image", "disc", "iso img vhd vdi qcow2"],
    pdf: ["PDF", "file-text", "pdf"],
    text: ["Document", "file-text", "doc docx odt rtf txt md tex epub pages log"],
    sheet: ["Table", "file-spreadsheet", "xls xlsx ods csv tsv numbers"],
    slides: ["Slides", "presentation", "ppt pptx odp key"],
    code: ["Code", "file-code", "c h cpp hpp ino py js jsx tsx java kt dart rs go rb php sh bash lua qml html css scss json yaml yml toml xml sql nix ps1 bat cmd m v vhd vhdl asm s"],
    font: ["Font", "file-type", "ttf otf woff woff2"]
};
var byEnding = {};
for (var g in groups) groups[g][2].split(" ").forEach(function (e) { if (!byEnding[e]) byEnding[e] = g; });

function ending(name) { var i = name.lastIndexOf("."); return i > 0 ? name.slice(i + 1).toLowerCase() : ""; }
function stem(name) { var m = /^(.+?)(\.tar)?\.[^.]+$/.exec(name); return m ? m[1] : name; }   // what a rename selects
function group(name, dir) { return dir ? "folder" : byEnding[ending(name)] || "file"; }
function kind(name, dir) { var k = group(name, dir); return k === "folder" ? "Folder" : k === "file" ? (ending(name) ? ending(name).toUpperCase() + " file" : "File") : groups[k][0]; }
function icon(name, dir) { var k = group(name, dir); return k === "folder" ? "folder" : k === "file" ? "file" : groups[k][1]; }

function size(b) {
    if (b < 0 || b === undefined || b === null || isNaN(b)) return "";
    if (b < 1000) return b + (b === 1 ? " byte" : " bytes");
    var u = ["kB", "MB", "GB", "TB"], i = -1;
    do { b /= 1000; i++; } while (b >= 999.5 && i < 3);
    return (b < 9.95 ? b.toFixed(1) : Math.round(b)) + " " + u[i];
}

// Days are counted by the calendar, so "Yesterday" starts at midnight.
function when(ms, now) {
    if (!ms) return "";
    var d = new Date(ms), n = new Date(now), days = Math.round((new Date(n.getFullYear(), n.getMonth(), n.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 864e5);
    var h = d.getHours() % 12 || 12, clock = h + ":" + ("0" + d.getMinutes()).slice(-2) + (d.getHours() < 12 ? " am" : " pm");
    var month = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.getMonth()];
    if (days === 0) return "Today, " + clock;
    if (days === 1) return "Yesterday, " + clock;
    if (d.getFullYear() === n.getFullYear()) return d.getDate() + " " + month + ", " + clock;
    return d.getDate() + " " + month + " " + d.getFullYear();
}

// "photo 2" before "photo 10", small and capital letters alike.
function natural(a, b) {
    var x = a.toLowerCase().match(/\d+|\D+/g) || [], y = b.toLowerCase().match(/\d+|\D+/g) || [];
    for (var i = 0; i < Math.min(x.length, y.length); i++) {
        if (x[i] === y[i]) continue;
        var p = /^\d/.test(x[i]), q = /^\d/.test(y[i]);
        if (p && q && Number(x[i]) !== Number(y[i])) return Number(x[i]) - Number(y[i]);
        if (p !== q) return p ? -1 : 1;
        if (!p) return x[i].localeCompare(y[i]);
    }
    return x.length - y.length || (a < b ? -1 : a > b ? 1 : 0);
}

// rows: [{ name, dir, size, time }]. Folders come first whatever the order is.
function sort(rows, by, reversed) {
    var f = reversed ? -1 : 1;
    return rows.slice().sort(function (a, b) {
        if (a.dir !== b.dir) return a.dir ? -1 : 1;
        var d = by === "time" ? b.time - a.time : by === "size" ? (a.dir ? 0 : b.size - a.size) : by === "kind" ? kind(a.name, a.dir).localeCompare(kind(b.name, b.dir)) : 0;
        return f * (d || natural(a.name, b.name));
    });
}

// The steps of a path for the address row: [{ name, path }]. drives: [{ name, path }], a path on one of them starts there.
function crumbs(path, home, drives) {
    var out = [], rest = path, at = "";
    var on = (drives || []).filter(function (d) { return d.path && d.path !== "/" && (path === d.path || path.indexOf(d.path + "/") === 0); })[0];
    if (on) { out.push({ name: on.name, path: on.path }); at = on.path; rest = path.slice(at.length); }
    else if (path === home || path.indexOf(home + "/") === 0) { out.push({ name: "Home", path: home }); at = home; rest = path.slice(home.length); }
    else out.push({ name: "Computer", path: "/" });
    rest.split("/").forEach(function (p) { if (p) { at += "/" + p; out.push({ name: p, path: at }); } });
    return out;
}
function parent(path) { var i = path.replace(/\/+$/, "").lastIndexOf("/"); return i <= 0 ? "/" : path.slice(0, i); }
function base(path) { return path.replace(/\/+$/, "").split("/").pop() || "/"; }

function nameProblem(name, taken) {
    if (!name.trim()) return "Type a name.";
    if (name === "." || name === ".." || name.indexOf("/") >= 0) return "A name cannot contain /.";
    if (unescape(encodeURIComponent(name)).length > 255) return "This name is too long.";
    return taken.indexOf(name) >= 0 ? "There is already something with this name." : "";
}
function uri(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }
function fromUris(text) {
    return String(text).split(/\r?\n/).filter(function (l) { return l.indexOf("file://") === 0; })
        .map(function (l) { try { return decodeURIComponent(l.slice(7).replace(/^localhost/, "")).replace(/(.)\/$/, "$1"); } catch (e) { return ""; } }).filter(Boolean);
}
