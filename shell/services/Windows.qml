pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.theme

// Running programs, and what the bar can do with their windows. See "minimise" in hypr/buba.lua.
Singleton {
    id: root
    function handle(t) { return Hyprland.toplevels.values.find(h => h.wayland === t) ?? null; }
    function minimized(t) { return handle(t)?.workspace?.name === "special:minimized"; }
    function show(t) {
        const h = handle(t);
        if (h && minimized(t)) Hyprland.dispatch('function() buba.bring("0x' + h.address.replace(/^0x/, "") + '") end');
        else t.activate();
    }
    function minimize(t) { t.minimized = true; }     // reaches buba.lua as "window.minimize"

    // Pinned programs first, then the others in the order they were started: [{ id, entry, windows, pinned }]
    readonly property int known: DesktopEntries.applications.values.length      // the list of programs comes in a moment after the start
    readonly property var groups: {
        if (known < 0) return [];
        const out = Prefs.pinned.map(p => ({ id: p, windows: [], pinned: true }));
        for (const t of ToplevelManager.toplevels.values) {
            const e = DesktopEntries.heuristicLookup(t.appId), g = out.find(x => x.id === t.appId || e && x.id === e.id);
            if (g) g.windows.push(t); else out.push({ id: e?.id ?? t.appId, windows: [t], pinned: false });
        }
        return out.map(g => Object.assign(g, { entry: DesktopEntries.byId(g.id) ?? DesktopEntries.heuristicLookup(g.id) })).filter(g => g.windows.length || g.entry);
    }
    function start(entry) {
        if (!entry) return;
        const n = Object.assign({}, Prefs.launches);
        n[entry.id] = (n[entry.id] ?? 0) + 1;
        Prefs.launches = n;
        if (entry.runInTerminal) Quickshell.execDetached([Config.terminal, "-e"].concat(entry.command)); else entry.execute();
    }
    function pin(id, on) { Prefs.pinned = on ? Prefs.pinned.concat([id]) : Prefs.pinned.filter(p => p !== id); }
}
