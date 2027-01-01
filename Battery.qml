import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Quvvat haqida bildirishnomalar
Scope {
    id: b
    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev?.isLaptopBattery ?? false
    readonly property int level: present ? Math.round(dev.percentage * 100) : -1
    readonly property bool plugged: !UPower.onBattery
    property int warned: 100       // oxirgi ogohlantirilgan chegara
    property bool ready: false     // ishga tushishda zaryad xabari chiqmasin

    Timer { interval: 3000; running: true; onTriggered: { b.ready = true; b.check() } }

    function send(title, body, urgency) {
        Quickshell.execDetached(["notify-send", "-a", Tr.t("Quvvat"), "-u", urgency || "normal", title, body])
    }
    function check() {
        if (!ready || level < 0) return
        if (plugged) { warned = 100; return }
        const limit = level <= 10 ? 10 : level <= 20 ? 20 : 100
        if (limit >= warned) return
        warned = limit
        if (limit === 10) send(Tr.t("Quvvat juda kam: ") + level + "%", Tr.t("Zaryadlagichni hozir ulang"), "critical")
        else send(Tr.t("Quvvat kam: ") + level + "%", Tr.t("Zaryadlagichni ulang"))
    }
    onLevelChanged: check()
    onPluggedChanged: {
        if (!ready || !present) return
        send(plugged ? Tr.t("Zaryadlanmoqda") : Tr.t("Zaryadlagich uzildi"), Tr.t("Quvvat ") + level + "%")
        check()
    }
}
