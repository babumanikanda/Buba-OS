.pragma library
// The keys of hypr/buba.lua, for the Shortcuts page and the welcome panel. tests/logic.js compares both.
var groups = [
    { title: "Find and open", keys: [["Super", "Apps, files and sums"], ["Super E", "Files"], ["Super Enter", "Terminal"], ["Super B", "Browser"], ["Super I", "Settings"]] },
    { title: "Windows", keys: [["Super M", "Maximise, and back"], ["Super N", "Minimise"], ["Super Q", "Close"], ["Alt Tab", "Next window"], ["Super T", "Free or side by side"], ["Super F", "Full screen"], ["Super ← → ↑ ↓", "Go to a window"], ["Super Shift ← → ↑ ↓", "Move a window"], ["Super 1…9", "Go to a workspace"], ["Super Shift 1…9", "Send a window there"]] },
    { title: "Panels", keys: [["Super A", "Quick settings"], ["Super H", "Home panel"], ["Super V", "Clipboard history"], ["Super Esc", "Power menu"]] },
    { title: "Screen", keys: [["Print", "Picture of an area"], ["Shift Print", "Picture of the screen"], ["Super L", "Lock"]] },
    { title: "If something is stuck", keys: [["Super Shift R", "Restart the bar"], ["Super Shift B", "Safe mode without effects"], ["Super Shift E", "Leave the session"]] }
];
