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
        visible: ns.popups.length > 0 || leaving.running
        Timer { id: leaving; interval: Motion.longMs + 50 }
        Connections { target: ns; function onPopupsChanged() { leaving.restart() } }
        anchors { top: true; right: true }
        implicitWidth: 392
        implicitHeight: 720   // bosish faqat mask ichida
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-notifications"
        mask: Region { item: list }

        ListView {
            id: list
            interactive: false
            height: contentHeight
            model: ScriptModel { values: ns.popups }
            x: 6; y: 6
            width: 380
            spacing: 8
            add: Transition {
                Anim { property: "x"; from: 48; to: 0; easing.bezierCurve: Motion.decelerate }
                Anim { property: "opacity"; from: 0; to: 1 }
            }
            remove: Transition {
                Anim { property: "x"; to: 400; duration: Motion.shortMs; easing.bezierCurve: Motion.accelerate }
                Anim { property: "opacity"; to: 0; duration: Motion.shortMs }
            }
            displaced: Transition { Anim { property: "y" } Anim { property: "x"; to: 0 } Anim { property: "opacity"; to: 1 } }
            delegate: NotifCard {
                    id: popup
                    required property var modelData
                    n: modelData
                    width: list.width
                    HoverHandler { id: hover }
                    Timer { interval: 5000; running: !hover.hovered && !popup.critical; onTriggered: ns.hide(popup.modelData) }
                }
        }
    }
}
