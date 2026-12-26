pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
Singleton { readonly property int count: SystemTray.items.values.length }
