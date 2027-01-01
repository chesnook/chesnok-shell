import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Screensaver va avtoqulfni boshqarish (holat Prefs da saqlanadi)
Scope {
    id: idle
    property var saver                 // Screensaver.qml
    property var locker                // Lock.qml

    function toggleSaver() { Prefs.set("saverOn", !Prefs.saverOn) }
    function toggleLock() { Prefs.set("lockOn", !Prefs.lockOn) }

    IdleMonitor {
        enabled: Prefs.saverOn
        timeout: Prefs.saverSec
        respectInhibitors: true
        onIsIdleChanged: isIdle ? idle.saver.show() : idle.saver.hide()
    }
    IdleMonitor {
        enabled: Prefs.lockOn
        timeout: Prefs.lockSec
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) { idle.saver.hide(); idle.locker.lock() }
    }

    // qs -c chesnok-shell ipc call idle saver | lock
    IpcHandler {
        target: "idle"
        function saver(): void { idle.toggleSaver() }
        function lock(): void { idle.toggleLock() }
    }
}
