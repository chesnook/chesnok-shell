import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Bildirishnoma serveri va popup oynasi
Scope {
    id: ns
    readonly property bool dnd: Prefs.dnd   // bezovta qilinmasin (saqlanadi)
    property bool quiet: false      // tarix ochiq paytda popup chiqmaydi
    property var popups: []
    readonly property var history: server.trackedNotifications.values.slice().reverse()

    function hide(n) {
        popups = popups.filter(x => x !== n)
        if (n.transient) n.expire()
    }
    function clear() { for (const n of history) n.dismiss() }

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: (n) => {
            const show = (!ns.dnd || n.urgency === NotificationUrgency.Critical) && !ns.quiet
            if (!show && n.transient) return
            n.tracked = true
            n.closed.connect(() => ns.popups = ns.popups.filter(x => x !== n))
            if (show) ns.popups = [n].concat(ns.popups.filter(x => x !== n)).slice(0, 4)
            if (ns.history.length > 50) ns.history[ns.history.length - 1].dismiss()
        }
    }
    onQuietChanged: if (quiet) for (const n of popups.slice()) hide(n)

    PanelWindow {
        visible: ns.popups.length > 0
        anchors { top: true; right: true }
        implicitWidth: 392
        implicitHeight: Math.max(1, list.implicitHeight + 16)
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-notifications"
        mask: Region { item: list }

        Column {
            id: list
            x: 6; y: 6
            width: 380
            spacing: 8
            Repeater {
                model: ScriptModel { values: ns.popups }
                delegate: NotifCard {
                    id: popup
                    required property var modelData
                    n: modelData
                    width: list.width
                    transform: Jelly { id: jelly; item: popup }
                    Component.onCompleted: jelly.pop(0)
                    HoverHandler { id: hover }
                    Timer { interval: 5000; running: !hover.hovered && !popup.critical; onTriggered: ns.hide(popup.modelData) }
                }
            }
        }
    }
}
