pragma Singleton
import QtQuick
import Quickshell

// Material 3 harakat tokenlari: hamma animatsiya shu yerdan oladi
Singleton {
    readonly property var standard: [0.2, 0, 0, 1, 1, 1]
    readonly property var decelerate: [0.05, 0.7, 0.1, 1, 1, 1]   // kirish
    readonly property var accelerate: [0.3, 0, 0.8, 0.15, 1, 1]   // chiqish
    readonly property int shortMs: 200 / Prefs.speed
    readonly property int mediumMs: 300 / Prefs.speed
    readonly property int longMs: 450 / Prefs.speed
}
