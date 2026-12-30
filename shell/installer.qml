//@ pragma AppId buba.installer
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Io
import qs.installer

// The installer of the live system: `buba installer`. nixos/buba-install.sh does the work and checks every answer again.
ShellRoot {
    IpcHandler { target: "installer"; function open(page: string): void {} }     // a second start only brings the window to the front
    InstallerWindow { id: win }
}
