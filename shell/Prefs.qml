pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Barcha sozlamalar: ~/.config/chesnok-shell.json
Singleton {
    id: p
    property string lang: "uz"        // uz | ru | en
    property bool dnd: false
    property bool saverOn: true
    property int saverSec: 150
    property bool lockOn: true
    property int lockSec: 600
    property bool clock12: false
    property int musicPause: 30       // soniya
    property real opacity: 0.95       // panel va oynalar shaffofligi
    property real zoom: 1             // oynalar kattaligi
    property real barZoom: 1          // yuqori panel kattaligi
    property int radius: 32           // oyna burchaklari
    property real speed: 1            // animatsiya tezligi
    property real bounce: 1           // sakrash kuchi
    property bool barOpen: false      // panel doim yoyiq
    property bool corners: true       // burchak tugmalari
    readonly property string timeFormat: clock12 ? "h:mm AP" : "HH:mm"
    readonly property var keys: ["lang", "dnd", "saverOn", "saverSec", "lockOn", "lockSec", "clock12", "musicPause",
        "opacity", "zoom", "barZoom", "radius", "speed", "bounce", "barOpen", "corners"]

    function set(key, value) {
        p[key] = value
        saveTimer.restart()
    }
    // slayder surilganda faylga har safar yozilmasin
    Timer {
        id: saveTimer
        interval: 300
        onTriggered: {
            const o = {}
            for (const k of p.keys) o[k] = p[k]
            store.setText(JSON.stringify(o))
        }
    }
    function resetLook() {
        const d = { opacity: 0.95, zoom: 1, barZoom: 1, radius: 32, speed: 1, bounce: 1, barOpen: false, corners: true }
        for (const k in d) set(k, d[k])
    }

    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.config/chesnok-shell.json"
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const o = JSON.parse(text())
                for (const k of p.keys) if (typeof o[k] === typeof p[k]) p[k] = o[k]
            } catch (e) {}
        }
        onLoadFailed: legacy.path = Quickshell.env("HOME") + "/.cache/quickshell-idle"
    }
    // eski screensaver/avtoqulf holatini bir marta ko'chirib olamiz
    FileView {
        id: legacy
        printErrors: false
        onLoaded: {
            try {
                const o = JSON.parse(text())
                p.saverOn = o.saver !== false
                p.lockOn = o.lock !== false
            } catch (e) {}
        }
    }
}
