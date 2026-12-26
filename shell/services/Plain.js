.pragma library
// Notification text without markup. We do not offer markup, but many apps send it anyway.
// Only the tags of the notification standard go, so "if x < 5 and y > 3" keeps its middle.
var chars = { lt: "<", gt: ">", quot: '"', apos: "'", "#39": "'", nbsp: " ", amp: "&" };
function plain(t) {
    return String(t || "").replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(b|i|u|a|p|span|img)(\s[^>]*)?\/?>/gi, "")
        .replace(/&(lt|gt|quot|apos|#39|nbsp|amp);/g, function (m, k) { return chars[k]; }).trim();
}
