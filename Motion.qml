pragma Singleton
import QtQuick
import Quickshell

// Material 3 harakat tokenlari: hamma animatsiya shu yerdan oladi
Singleton {
    readonly property var standard: [0.2, 0, 0, 1, 1, 1]
    readonly property var decelerate: [0.05, 0.7, 0.1, 1, 1, 1]   // kirish
    readonly property var accelerate: [0.3, 0, 0.8, 0.15, 1, 1]   // chiqish
    // M3 Expressive: joy va o'lcham uchun yengil "prujina"; kuchi sozlamadan
    readonly property var expressive: [0.38, 1 + 0.21 * Prefs.bounce, 0.22, 1, 1, 1]
    readonly property int spatialMs: 450 / Prefs.speed
    // katta oynalar uzoqroq yo'l bosadi, shuning uchun vaqti ham uzunroq
    readonly property var panel: [0.3, 0, 0.1, 1, 1, 1]
    readonly property int panelInMs: 550 / Prefs.speed
    readonly property int panelOutMs: 380 / Prefs.speed
    readonly property int shortMs: 150 / Prefs.speed
    readonly property int mediumMs: 240 / Prefs.speed
    readonly property int longMs: 350 / Prefs.speed
}
