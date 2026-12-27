pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme

// The usual folders and the drives. `udisksctl monitor` says when a stick was plugged in, so nothing is polled.
Singleton {
    id: root
    property var folders: [{ name: "Home", path: Config.home, icon: "house" }]
    property var drives: []           // [{ dev, name, path, size, removable, locked, open }]
    readonly property string bin: "bin:"
    property bool moving: false

    function icon(path) { return folders.find(f => f.path === path)?.icon ?? ""; }
    function open(d, then) { if (d.path) then(d.path); else Jobs.run("Opening " + d.name, ["mount", d.dev], p => { refresh(); if (p.length) then(p[0]); }); }
    function eject(d) { Jobs.run("Ejecting " + d.name, ["eject", d.dev].concat(d.removable ? ["off"] : []), () => refresh()); }
    function refresh() { lister.running = true; }
    Component.onCompleted: refresh()

    Process {
        running: true
        command: ["sh", "-c", 'for d in DOCUMENTS DOWNLOAD PICTURES MUSIC VIDEOS; do printf "%s\\n" "$(xdg-user-dir $d)"; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const names = ["Documents", "Downloads", "Pictures", "Music", "Videos"], icons = ["file-text", "download", "image", "music", "file-video"];
                root.folders = root.folders.slice(0, 1).concat(text.split("\n").slice(0, 5).map((p, i) => ({ name: names[i], path: p, icon: icons[i] })).filter(f => f.path && f.path !== Config.home));
            }
        }
    }
    Process { running: true; command: ["udisksctl", "monitor"]; stdout: SplitParser { onRead: wait.restart() } }
    Timer { id: wait; interval: 400; onTriggered: root.refresh() }
    Process {
        id: lister
        command: ["buba-fs", "drives"]
        stdout: StdioCollector {
            onStreamFinished: {
                let tree = [];
                try { tree = JSON.parse(text).blockdevices; } catch (e) {}
                const flat = [], walk = (d, up) => { d.up = up; flat.push(d); (d.children ?? []).forEach(c => walk(c, d)); };
                tree.forEach(d => walk(d, null));
                const hidden = ["c12a7328-f81f-11d2-ba4b-00a0c93ec93b", "0xef", "e3c9e316-0b5c-4db8-817d-f92df00215ae", "de94bba4-06d1-4d40-a16a-bfd50179d6ac", "0x27"];
                root.drives = flat.filter(d => d.fstype && !["swap", "squashfs", "crypto_LUKS", "LVM2_member"].includes(d.fstype) && !hidden.includes((d.parttype ?? "").toLowerCase()) && d.label !== "BUBA_OS" && d.label !== "EFIBOOT" && d.type !== "loop")
                    .filter(d => !d.mountpoints?.some(m => m && !m.startsWith("/run/media") && !m.startsWith("/media") && !m.startsWith("/mnt")))
                    .map(d => ({ dev: d.path, name: d.label || (d.size >= 1e9 ? Math.round(d.size / 1e9) + " GB drive" : "Small drive"), path: d.mountpoints?.find(m => m) ?? "", size: d.size,
                                 locked: d.fstype === "BitLocker", removable: !!(d.rm || d.hotplug || d.up?.rm || d.up?.hotplug || d.up?.tran === "usb") }));
            }
        }
    }
}
