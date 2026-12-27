//@ pragma AppId buba.settings
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io
import qs.settings

// The Settings app: `buba settings [PAGE]`. What it changes is saved in state.json and config.json, and the shell follows those files.
ShellRoot {
    IpcHandler { target: "settings"; function open(page: string): void { if (page) win.page = page; } }
    SettingsWindow { id: win; page: Quickshell.env("BUBA_PAGE") || "look"; onClosed: Qt.quit() }
}
