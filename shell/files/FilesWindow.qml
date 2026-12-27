import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import qs.theme
import qs.kit
import "Kinds.js" as Kinds

AppWindow {
    id: win
    property string start
    signal another(string path)

    // --- where we are
    property var trail: []
    property int step: -1
    readonly property string path: trail[step] ?? ""
    readonly property bool inBin: path === Places.bin
    property string words: ""             // what the search field holds
    readonly property bool searching: words.trim().length > 1 && !inBin
    property var place: ({ here: true, writable: true, free: 0, total: 0 })
    readonly property bool canWrite: place.here && place.writable && !inBin
    title: inBin ? "Bin" : searching ? "Search in " + Kinds.base(path) : path === Config.home ? "Home" : Kinds.base(path)
    Component.onCompleted: { go(start); board.forceActiveFocus(); }

    function go(p) {
        if (!p || p === path) return;
        trail = trail.slice(0, step + 1).concat([p]);
        step = trail.length - 1;
    }
    function back(d) { const to = step + d; if (to >= 0 && to < trail.length) step = to; }
    function up() { if (!inBin && path !== "/") { const from = path; go(Kinds.parent(path)); want = [from]; } }
    // Handlers can run before the properties that follow from the same change, so they look at `path` and `words` themselves.
    // The old list goes at once: nobody should act on files of another folder.
    onPathChanged: {
        find.text = ""; words = ""; picked = ({}); cursor = -1; ready = false; rows = [];
        look();
        if (path === Places.bin) binner.running = true; else gather.restart();
    }
    function look() { asker.exec(["buba-fs", "place", path]); }
    Process {
        id: asker
        stdout: StdioCollector { onStreamFinished: { const f = text.trim().split(" "); if (!win.inBin) win.place = f[0] === "gone" ? { here: false } : { here: true, writable: f[0] === "yes", free: f[1] * f[3], total: f[2] * f[3] }; else win.place = { here: true, writable: true }; } }
    }

    // --- what is in it: [{ key, name, path, dir, size, time }]
    property var rows: []
    property bool ready: false
    property var want: []                 // paths to select as soon as they appear
    readonly property var ordered: Kinds.sort(rows, Prefs.filesSort, Prefs.filesReversed)
    onOrderedChanged: {
        if (!want || !chosen) return;         // still being created
        const have = ordered.map(r => r.path);
        if (want.length && want.some(p => have.includes(p))) { choose(want.filter(p => have.includes(p))); want = []; }
        else if (chosen.length !== Object.keys(picked).length) choose(chosen.map(r => r.path));
    }
    function row(name, path, dir, size, time) { return { key: path + "|" + size + "|" + time, name: name, path: path, dir: dir, size: size, time: time }; }
    FolderListModel {
        id: folder
        folder: !win.path || win.inBin ? "file:///var/empty" : Kinds.uri(win.path)
        showDirs: true; showHidden: Prefs.filesHidden; showOnlyReadable: false; sortField: FolderListModel.Unsorted
        onCountChanged: gather.restart()
        onStatusChanged: gather.restart()
        onDataChanged: gather.restart()
        onModelReset: gather.restart()
    }
    Timer {
        id: gather; interval: 30
        onTriggered: {
            if (win.inBin || win.searching || folder.status !== FolderListModel.Ready) return;
            const out = [];
            for (let i = 0; i < folder.count; i++)
                out.push(win.row(folder.get(i, "fileName"), folder.get(i, "filePath"), folder.get(i, "fileIsDir"), folder.get(i, "fileSize"), folder.get(i, "fileModified").getTime()));
            win.rows = out;
            win.ready = true;
        }
    }
    onWordsChanged: { finder.running = false; if (words.trim().length > 1) pause.restart(); else { pause.stop(); gather.restart(); } }
    Timer { id: pause; interval: 220; onTriggered: { win.ready = false; finder.command = ["buba-fs", "search", win.path, win.words.trim(), Prefs.filesHidden ? "yes" : "no"]; finder.running = true; } }
    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: {
                if (!win.searching) return;
                win.rows = text.split("\n").filter(l => l).map(l => { const f = l.split("\t"), p = f.slice(3).join("\t"); return win.row(Kinds.base(p), p, f[0] === "d", Number(f[1]), Number(f[2]) * 1000); });
                win.ready = true;
            }
        }
    }
    Process {
        id: binner
        command: ["buba-fs", "bin"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!win.inBin) return;
                win.rows = text.split("\n").filter(l => l).map(l => {
                    const f = l.split("\t"), from = decodeURIComponent(f[1]);
                    return Object.assign(win.row(Kinds.base(from), f[0], f[3] === "d", Number(f[4]), new Date(f[2]).getTime()), { from: Kinds.parent(from) });
                });
                win.ready = true;
            }
        }
    }
    Connections { target: Jobs; function onFinished(paths) { if (win.inBin) binner.running = true; else { look(); gather.restart(); if (paths.some(p => Kinds.parent(p) === win.path)) win.want = paths; } } }

    // --- what is selected
    property var picked: ({})             // path -> true
    property int cursor: -1               // row under the keyboard
    property int anchor: -1               // where a range starts
    readonly property var chosen: ordered.filter(r => picked[r.path])
    function choose(paths) { const p = {}; paths.forEach(x => p[x] = true); picked = p; if (paths.length) { cursor = ordered.findIndex(r => r.path === paths[0]); anchor = cursor; view.item?.reveal(cursor); } }
    function all() { const p = {}; ordered.forEach(r => p[r.path] = true); picked = p; }      // without moving the view
    function press(i, mods) {
        const r = ordered[i];
        if (!r) return;
        if (mods & Qt.ShiftModifier && anchor >= 0) { const p = {}; for (let k = Math.min(anchor, i); k <= Math.max(anchor, i); k++) p[ordered[k].path] = true; picked = p; }
        else if (mods & Qt.ControlModifier) { const p = Object.assign({}, picked); if (p[r.path]) delete p[r.path]; else p[r.path] = true; picked = p; anchor = i; }
        else { picked = ({ [r.path]: true }); anchor = i; }
        cursor = i;
    }
    function walk(d, mods) {
        if (!ordered.length) return;
        const i = cursor < 0 ? 0 : Math.max(0, Math.min(ordered.length - 1, cursor + d));
        press(i, mods & Qt.ShiftModifier);
        view.item?.reveal(i);
    }

    // Not in the sidebar row: the list is made new as soon as the drive is open, and an answer to a row that is gone is lost.
    function openDrive(d) { Places.open(d, p => { go(p); takeKeys(); }); }
    function takeKeys() { board.forceActiveFocus(); }

    // --- what can be done
    function open(r) {
        if (inBin) return;
        if (r.dir) go(r.path);
        else Jobs.run("Opening " + r.name, ["launch", r.path]);
    }
    function openAll() { if (chosen.length === 1) open(chosen[0]); else chosen.filter(r => !r.dir).slice(0, 12).forEach(open); }
    function hold(cut) { if (chosen.length && !inBin) Jobs.hold(chosen.map(r => r.path), cut); }
    function paste(to) { paster.to = to ?? path; paster.running = true; }
    function put(job, to, files, done) {      // asks first when names are taken
        if (!files.length) return;
        clash.exec(["buba-fs", "conflicts", to].concat(files));
        clash.then = names => {
            const go = way => Jobs.run((job === "copy" ? "Copying " : "Moving ") + win.count(files.length), [job, to, way].concat(files), done);
            if (!names.length) go("keep");
            else ask.show({ title: names.length === 1 ? "“" + names[0] + "” is already there" : names.length + " of these are already there", text: "What you replace goes to the bin.",
                buttons: [{ text: "Skip", run: () => go("skip") }, { text: "Replace", run: () => go("replace") }, { text: "Keep both", on: true, run: () => go("keep") }] });
        };
    }
    Process { id: clash; property var then; stdout: StdioCollector { onStreamFinished: clash.then(text.split("\n").filter(l => l)) } }
    Process {   // the clipboard, which another program may have filled in the meantime
        id: paster
        property string to
        command: ["wl-paste", "--no-newline", "--type", "text/uri-list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const files = Kinds.fromUris(text), ours = files.length === 0 || files.join("\n") === Jobs.held.join("\n");
                if (ours) win.put(Jobs.cut ? "move" : "copy", paster.to, Jobs.held, () => { if (Jobs.cut) Jobs.held = []; });
                else win.put("copy", paster.to, files);
            }
        }
    }
    function count(n) { return n === 1 ? "1 item" : n + " items"; }
    function bin() { if (!chosen.length) return; if (inBin) return; Jobs.run("Moving to the bin", ["trash"].concat(chosen.map(r => r.path))); }
    function restore() { if (chosen.length) Jobs.run("Putting back", ["restore"].concat(chosen.map(r => r.path))); }
    function empty() {
        ask.show({ title: "Empty the bin?", text: count(rows.length) + " will be deleted for good. This cannot be undone.", buttons: [{ text: "Cancel" }, { text: "Empty bin", danger: true, run: () => Jobs.run("Emptying the bin", ["empty"]) }] });
    }
    function rename(r) {
        ask.show({ title: "Rename", field: r.name, stem: r.dir ? r.name.length : Kinds.stem(r.name).length, check: t => t === r.name ? "" : Kinds.nameProblem(t, rows.map(x => x.name)),
            buttons: [{ text: "Cancel" }, { text: "Rename", on: true, run: t => { if (t !== r.name) Jobs.run("Renaming", ["rename", r.path, t]); } }] });
    }
    function create(folder) {
        ask.show({ title: folder ? "New folder" : "New text file", field: folder ? "New folder" : "New text.txt", stem: folder ? 10 : 8, check: t => Kinds.nameProblem(t, rows.map(x => x.name)),
            buttons: [{ text: "Cancel" }, { text: "Create", on: true, run: t => Jobs.run("Creating", [folder ? "folder" : "file", path, t]) }] });
    }
    function terminal(p) { Quickshell.execDetached({ command: [Config.terminal], workingDirectory: p }); }

    function menuFor(x, y) {
        const one = chosen.length === 1 ? chosen[0] : null, line = { line: true };
        if (inBin) menu.show(x, y, [{ icon: "archive-restore", text: "Put back", run: restore }], board);
        else menu.show(x, y, [
            { icon: one?.dir ? "folder-open" : "external-link", text: "Open", hint: "Enter", run: openAll },
            one && !one.dir ? { icon: "layers", text: "Open with…", run: () => withApp.show(one) } : null,
            one?.dir ? { icon: "app-window", text: "Open in a new window", run: () => another(one.path) } : null,
            one?.dir ? { icon: "terminal", text: "Open terminal here", run: () => terminal(one.path) } : null,
            line,
            { icon: "scissors", text: "Cut", hint: "Ctrl X", off: !canWrite, run: () => hold(true) },
            { icon: "copy", text: "Copy", hint: "Ctrl C", run: () => hold(false) },
            one?.dir && Jobs.held.length ? { icon: "clipboard-paste", text: "Paste into this folder", run: () => paste(one.path) } : null,
            one ? { icon: "pencil", text: "Rename", hint: "F2", off: !canWrite, run: () => rename(one) } : null,
            one && Kinds.group(one.name, one.dir) === "image" ? { icon: "wallpaper", text: "Use as wallpaper", run: () => Prefs.wallpaper = one.path } : null,
            one && Kinds.group(one.name, one.dir) === "archive" ? { icon: "archive-restore", text: "Extract here", off: !canWrite, run: () => Quickshell.execDetached(["file-roller", "--extract-here", one.path]) }
                : { icon: "archive", text: "Compress…", off: !canWrite, run: () => Quickshell.execDetached(["file-roller", "--add"].concat(chosen.map(r => r.path))) },
            line,
            { icon: "trash-2", text: "Move to bin", hint: "Del", danger: true, off: !canWrite, run: bin },
            line,
            { icon: "info", text: "Properties", hint: "Alt Enter", run: () => about.show(chosen) }
        ], board);
    }
    function menuHere(x, y) {
        const line = { line: true };
        if (inBin) menu.show(x, y, [{ icon: "trash-2", text: "Empty bin", danger: true, off: !rows.length, run: empty }], board);
        else menu.show(x, y, [
            { icon: "folder-plus", text: "New folder", hint: "Ctrl Shift N", off: !canWrite, run: () => create(true) },
            { icon: "file-text", text: "New text file", off: !canWrite, run: () => create(false) },
            { icon: "clipboard-paste", text: "Paste", hint: "Ctrl V", off: !canWrite, run: () => paste() },
            line,
            { icon: Prefs.filesHidden ? "eye-off" : "eye", text: Prefs.filesHidden ? "Hide hidden files" : "Show hidden files", hint: "Ctrl H", run: () => Prefs.filesHidden = !Prefs.filesHidden },
            { icon: "circle-check", text: "Select all", hint: "Ctrl A", off: !rows.length, run: all },
            { icon: "terminal", text: "Open terminal here", run: () => terminal(path) },
            line,
            { icon: "info", text: "Properties", run: () => about.show([row(Kinds.base(path), path, true, 0, 0)]) }
        ], board);
    }
    function sortMenu(x, y) {
        const e = (k, t) => ({ icon: Prefs.filesSort === k ? "check" : "", text: t, run: () => Prefs.filesSort = k });
        menu.show(x, y, [e("name", "Name"), e("time", "Last changed"), e("size", "Size"), e("kind", "Kind"), { line: true },
            { icon: Prefs.filesReversed ? "check" : "", text: "The other way round", run: () => Prefs.filesReversed = !Prefs.filesReversed },
            { icon: Prefs.filesHidden ? "check" : "", text: "Hidden files", hint: "Ctrl H", run: () => Prefs.filesHidden = !Prefs.filesHidden }], board);
    }

    // --- sidebar
    sidebar: Flickable {
        anchors.fill: parent
        contentHeight: places.implicitHeight; clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: places
            width: parent.width; spacing: 2
            Repeater {
                model: Places.folders
                SideItem {
                    required property var modelData
                    slim: win.narrow; icon: modelData.icon; text: modelData.name; on: win.path === modelData.path
                    onClicked: { win.go(modelData.path); board.forceActiveFocus(); }
                    onMiddleClicked: win.another(modelData.path)
                    area.acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    DropArea { anchors.fill: parent; onEntered: d => d.accepted = d.hasUrls; onDropped: d => win.drop(d, parent.modelData.path); Rectangle { visible: parent.containsDrag; anchors.fill: parent; radius: Theme.rButton; color: "transparent"; border { width: 2; color: Theme.accent } } }
                }
            }
            SideItem { slim: win.narrow; icon: "trash-2"; text: "Bin"; on: win.inBin; onClicked: { win.go(Places.bin); board.forceActiveFocus(); } }
            Item { width: 1; height: 10 }
            Txt { visible: !win.narrow; leftPadding: 12; height: 26; text: "Drives"; color: Theme.dim; font.pixelSize: Theme.small; strong: true }
            SideItem { slim: win.narrow; icon: "laptop"; text: "This computer"; on: win.path === "/"; onClicked: { win.go("/"); board.forceActiveFocus(); } }
            Repeater {
                model: ScriptModel { values: Places.drives; objectProp: "dev" }
                SideItem {
                    id: drive
                    required property var modelData
                    readonly property var now: Places.drives.find(d => d.dev === modelData.dev) ?? modelData
                    slim: win.narrow; icon: now.locked ? "lock" : now.removable ? "usb" : "hard-drive"; text: now.name
                    label: text + ", " + Kinds.size(now.size)
                    on: !!now.path && (win.path === now.path || win.path.startsWith(now.path + "/"))
                    onClicked: win.openDrive(now)
                    Btn { visible: !!drive.now.path; implicitWidth: 28; implicitHeight: 28; quiet: true; iconSize: 14; icon: "eject"; label: "Eject " + drive.now.name
                          onClicked: { if (win.path.startsWith(drive.now.path)) win.go(Config.home); Places.eject(drive.now); } }
                }
            }
        }
    }

    // --- top row
    header: Item {
        anchors.fill: parent
        Row {
            id: arrows
            spacing: 2; anchors.verticalCenter: parent.verticalCenter
            Btn { quiet: true; icon: "arrow-left"; label: "Back"; enabled: win.step > 0; onClicked: win.back(-1) }
            Btn { quiet: true; icon: "arrow-right"; label: "Forward"; enabled: win.step < win.trail.length - 1; onClicked: win.back(1) }
            Btn { quiet: true; icon: "arrow-up"; label: "Up"; enabled: !win.inBin && win.path !== "/"; onClicked: win.up() }
        }
        Rectangle {
            id: address
            anchors { left: arrows.right; leftMargin: 6; right: tools.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            height: 36; radius: Theme.rButton; color: Theme.sheetCard; clip: true
            readonly property var crumbs: win.inBin ? [{ name: "Bin", path: Places.bin }] : Kinds.crumbs(win.path, Config.home, Places.drives)
            MouseArea { anchors.fill: parent; onClicked: if (!win.inBin) { typed.text = win.path; typed.visible = true; typed.input.forceActiveFocus(); typed.input.selectAll(); } }
            Row {
                visible: !typed.visible
                height: parent.height
                x: Math.min(4, address.width - width - 8)      // a long path shows its end
                Repeater {
                    model: address.crumbs
                    Row {
                        id: crumb
                        required property var modelData
                        required property int index
                        height: 36
                        Icon { visible: crumb.index > 0; name: "chevron-right"; size: 13; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                        Pressable {
                            height: 28; width: name.width + 16; radius: 9; anchors.verticalCenter: parent.verticalCenter
                            label: "Go to " + crumb.modelData.name
                            onClicked: win.go(crumb.modelData.path)
                            Txt { id: name; anchors.centerIn: parent; text: crumb.modelData.name; strong: crumb.index === address.crumbs.length - 1; color: strong ? Theme.text : Theme.dim; width: Math.min(implicitWidth, 220) }
                            DropArea { anchors.fill: parent; enabled: !win.inBin; onEntered: d => d.accepted = d.hasUrls; onDropped: d => win.drop(d, crumb.modelData.path) }
                        }
                    }
                }
            }
            Field {
                id: typed
                visible: false; anchors.fill: parent; color: "transparent"; placeholder: "Folder"
                input.onActiveFocusChanged: if (!input.activeFocus) visible = false
                input.Keys.onEscapePressed: { visible = false; board.forceActiveFocus(); }
                onAccepted: { const p = text.trim().replace(/^~/, Config.home).replace(/(.)\/+$/, "$1"); visible = false; board.forceActiveFocus(); win.go(p); }
            }
        }
        Row {
            id: tools
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 4
            Field {
                id: find
                visible: !win.inBin
                width: input.activeFocus || text ? (win.narrow ? 130 : 190) : 38; implicitHeight: 36
                color: input.activeFocus || text ? Theme.track : "transparent"
                icon: "search"; placeholder: input.activeFocus ? "Search here" : ""
                input.cursorVisible: input.activeFocus
                onTextChanged: win.words = text
                input.Keys.onEscapePressed: { text = ""; board.forceActiveFocus(); }
                input.Keys.onDownPressed: { board.forceActiveFocus(); win.walk(1, 0); }
                onAccepted: { board.forceActiveFocus(); win.walk(1, 0); }
                Behavior on width { enabled: !Theme.reducedMotion; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
            Btn { quiet: true; icon: Prefs.filesGrid ? "list" : "layout-grid"; label: Prefs.filesGrid ? "Show as a list" : "Show as pictures"; onClicked: Prefs.filesGrid = !Prefs.filesGrid }
            Btn { id: sorter; quiet: true; icon: "arrow-up-down"; label: "Order"; onClicked: { const p = mapToItem(win.overlay, 0, height + 4); win.sortMenu(p.x, p.y); } }
            Btn { id: plus; quiet: true; icon: "plus"; label: "New"; enabled: win.canWrite; onClicked: { const p = mapToItem(win.overlay, 0, height + 4); menu.show(p.x, p.y, [{ icon: "folder-plus", text: "New folder", hint: "Ctrl Shift N", run: () => win.create(true) }, { icon: "file-text", text: "New text file", run: () => win.create(false) }], board); } }
        }
    }

    // --- the files
    function drop(d, to) {
        const files = Kinds.fromUris(d.urls.join("\n"));
        d.accept(Qt.CopyAction);                       // the moving is done here, so the source must not delete anything
        put(d.source ? "drop" : "copy", to, files.filter(f => f !== to && Kinds.parent(f) !== to));
    }
    FocusScope {
        id: board
        anchors { fill: parent; bottomMargin: 36 }
        focus: true
        property string typedAhead: ""
        readonly property var app: win        // "win: win" inside a pane would mean the pane's own property
        Timer { id: forget; interval: 900; onTriggered: board.typedAhead = "" }
        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier, shift = e.modifiers & Qt.ShiftModifier, alt = e.modifiers & Qt.AltModifier, wide = view.item?.columns ?? 1;
            e.accepted = true;
            if (e.key === Qt.Key_Down) win.walk(wide, e.modifiers);
            else if (e.key === Qt.Key_Up) { if (alt) win.up(); else win.walk(-wide, e.modifiers); }
            else if (e.key === Qt.Key_Left) { if (alt) win.back(-1); else win.walk(-1, e.modifiers); }
            else if (e.key === Qt.Key_Right) { if (alt) win.back(1); else win.walk(1, e.modifiers); }
            else if (e.key === Qt.Key_Home) win.walk(-1e6, e.modifiers);
            else if (e.key === Qt.Key_End) win.walk(1e6, e.modifiers);
            else if (e.key === Qt.Key_PageDown) win.walk(wide * 4, e.modifiers);
            else if (e.key === Qt.Key_PageUp) win.walk(-wide * 4, e.modifiers);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (alt) { if (win.chosen.length) about.show(win.chosen); } else win.openAll(); }
            else if (e.key === Qt.Key_Backspace) win.up();
            else if (e.key === Qt.Key_Delete) win.bin();
            else if (e.key === Qt.Key_F2) { if (win.chosen.length === 1 && win.canWrite) win.rename(win.chosen[0]); }
            else if (e.key === Qt.Key_F5) { gather.restart(); look(); Places.refresh(); }
            else if (e.key === Qt.Key_Escape) win.choose([]);
            else if (e.key === Qt.Key_Menu) { const p = board.mapToItem(win.overlay, 40, 40); if (win.chosen.length) win.menuFor(p.x, p.y); else win.menuHere(p.x, p.y); }
            else if (ctrl && e.key === Qt.Key_A) win.all();
            else if (ctrl && e.key === Qt.Key_C) win.hold(false);
            else if (ctrl && e.key === Qt.Key_X) { if (win.canWrite) win.hold(true); }
            else if (ctrl && e.key === Qt.Key_V) { if (win.canWrite) win.paste(); }
            else if (ctrl && e.key === Qt.Key_F) find.input.forceActiveFocus();
            else if (ctrl && e.key === Qt.Key_L) { typed.text = win.path; typed.visible = true; typed.input.forceActiveFocus(); typed.input.selectAll(); }
            else if (ctrl && e.key === Qt.Key_H) Prefs.filesHidden = !Prefs.filesHidden;
            else if (ctrl && shift && e.key === Qt.Key_N) { if (win.canWrite) win.create(true); }
            else if (ctrl && e.key === Qt.Key_N) win.another(win.path);
            else if (ctrl && (e.key === Qt.Key_W || e.key === Qt.Key_Q)) win.closed();
            else if (!ctrl && !alt && e.text && e.text >= " ") {
                typedAhead += e.text.toLowerCase();
                forget.restart();
                const i = win.ordered.findIndex(r => r.name.toLowerCase().startsWith(typedAhead));
                if (i >= 0) { win.press(i, 0); view.item?.reveal(i); }
            }
            else e.accepted = false;
        }
        DropArea {
            anchors.fill: parent
            enabled: win.canWrite
            onEntered: d => d.accepted = d.hasUrls
            onDropped: d => win.drop(d, win.path)
        }
        Loader { id: view; anchors.fill: parent; focus: true; sourceComponent: Prefs.filesGrid && !win.inBin ? gridC : listC }
        Component { id: gridC; GridPane { win: board.app } }
        Component { id: listC; ListPane { win: board.app } }

        Column {   // nothing here
            visible: win.ready && win.rows.length === 0 || !win.place.here
            anchors.centerIn: parent; spacing: 10
            Icon { anchors.horizontalCenter: parent.horizontalCenter; size: 40; color: Theme.faint; name: win.inBin ? "trash-2" : win.searching ? "search" : !win.place.here ? "circle-alert" : "folder-open" }
            Txt { anchors.horizontalCenter: parent.horizontalCenter; text: !win.place.here ? "This folder is not here any more" : win.inBin ? "The bin is empty" : win.searching ? "Nothing found for “" + win.words.trim() + "”" : "This folder is empty"; color: Theme.dim }
            Btn { visible: !win.searching && win.canWrite; anchors.horizontalCenter: parent.horizontalCenter; icon: "folder-plus"; text: "New folder"; onClicked: win.create(true) }
        }
    }

    // --- bottom row
    Item {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 18; rightMargin: 14 }
        height: 36
        Rectangle { width: parent.width + 4; x: -4; height: 1; color: Theme.line }
        Txt {
            anchors.verticalCenter: parent.verticalCenter; width: parent.width - right.width - 16
            font.pixelSize: Theme.small; color: Jobs.error ? Theme.bad : Theme.dim
            text: Jobs.error || (win.chosen.length ? win.count(win.chosen.length) + " selected" + (win.chosen.some(r => r.dir) ? "" : ", " + Kinds.size(win.chosen.reduce((a, r) => a + r.size, 0)))
                : win.count(win.rows.length) + (win.searching && win.rows.length >= 500 ? " or more" : ""))
        }
        Row {
            id: right
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 10
            Row {
                visible: Jobs.busy && slow.shown
                spacing: 8
                Txt { height: 28; text: Jobs.now?.text ?? ""; font.pixelSize: Theme.small; width: Math.min(implicitWidth, 200) }
                Rectangle { width: 110; height: 6; radius: 3; color: Theme.track; anchors.verticalCenter: parent.verticalCenter; Rectangle { height: 6; radius: 3; color: Theme.accent; width: parent.width * Jobs.percent / 100; Behavior on width { NumberAnimation { duration: 200 } } } }
                Btn { implicitHeight: 28; quiet: true; text: "Stop"; font_: Theme.small; onClicked: Jobs.stop() }
            }
            Timer { id: slow; property bool shown: false; interval: 500; running: Jobs.busy; onRunningChanged: if (!running) shown = false; onTriggered: shown = true }   // quick jobs need no bar
            Btn { visible: win.inBin && win.rows.length > 0; implicitHeight: 28; danger: true; icon: "trash-2"; iconSize: 14; text: "Empty bin"; font_: Theme.small; onClicked: win.empty() }
            Btn { visible: win.inBin && win.chosen.length > 0; implicitHeight: 28; icon: "archive-restore"; iconSize: 14; text: "Put back"; font_: Theme.small; onClicked: win.restore() }
            Row {
                visible: win.place.here && !win.place.writable && !win.inBin; spacing: 5
                Icon { name: "lock"; size: 13; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter }
                Txt { height: 28; text: "Read only"; font.pixelSize: Theme.small; color: Theme.dim }
            }
            Txt { visible: !win.inBin && win.place.total > 0 && !Jobs.busy; height: 28; text: Kinds.size(win.place.free) + " free"; font.pixelSize: Theme.small; color: Theme.dim }
        }
    }

    Item {
        parent: win.overlay; anchors.fill: parent
        Popup { id: menu }
        Ask { id: ask; back: board }
        About { id: about; back: board }
        OpenWith { id: withApp; back: board }
    }
}
