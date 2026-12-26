.pragma library
// Rank an app for a query. Higher is better, 0 means no match.
function score(q, name, extra) {
    q = q.toLowerCase(); name = name.toLowerCase();
    if (!q) return 1;
    if (name === q) return 100;
    if (name.indexOf(q) === 0) return 80 - Math.min(20, name.length - q.length);
    if (name.split(/[\s\-_.]+/).some(function (w) { return w.indexOf(q) === 0; })) return 55;
    if (name.indexOf(q) > 0) return 40;
    if ((extra || "").toLowerCase().indexOf(q) >= 0) return 25;
    for (var i = 0, j = 0; i < name.length && j < q.length; i++) if (name[i] === q[j]) j++;
    return q.length > 2 && j === q.length ? 8 : 0;
}
