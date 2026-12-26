pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.theme
import "Plain.js" as Plain

Singleton {
    id: root
    readonly property var list: server.trackedNotifications.values.slice().reverse()
    readonly property int count: list.length
    property Notification toast: null
    property var times: ({})

    function body(n) { return Plain.plain(n?.body); }
    // Buttons that the app asks for. "default" is the click on the message itself.
    function buttons(n) { return (n?.actions ?? []).filter(a => a.identifier !== "default" && a.text).slice(0, 3); }
    function clear() { for (const n of list) n.dismiss(); }
    function age(n) {
        const m = Math.floor((Clock.now - (times[n.id] ?? Clock.now)) / 60000);
        return m < 1 ? "now" : m < 60 ? m + " min" : Math.floor(m / 60) + " h";
    }
    function imageOf(n) { return n.image || (n.appIcon ? Quickshell.iconPath(n.appIcon, true) : ""); }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true;
            root.times[n.id] = new Date();
            if (Prefs.dnd && n.urgency !== NotificationUrgency.Critical) return;
            root.toast = n;
            hide.interval = n.urgency === NotificationUrgency.Critical ? 12000 : 5000;
            hide.restart();
        }
    }
    Timer { id: hide; onTriggered: { const n = root.toast; root.toast = null; if (n?.transient) n.expire(); } }
    function hideToast() { hide.stop(); toast = null; }
    Connections { target: root.toast; function onClosed() { root.hideToast(); } }
}
