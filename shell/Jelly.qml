import QtQuick

// Material 3 kirish harakati: biroz kichikdan silliq kattalashadi (sakrashsiz)
Scale {
    id: enter
    property Item item
    property real k: 0     // 1 = boshlanish, 0 = joyida
    origin.x: item ? item.width / 2 : 0
    origin.y: item ? item.height / 2 : 0
    xScale: 1 - k * 0.07 * Prefs.bounce
    yScale: xScale

    function pop(delay) {
        anim.stop()
        wait.duration = Math.max(0, delay) * 0.2 / Prefs.speed
        k = 1
        anim.start()
    }

    property SequentialAnimation anim: SequentialAnimation {
        PauseAnimation { id: wait }
        Anim {
            target: enter; property: "k"; to: 0
            duration: Motion.spatialMs
            easing.bezierCurve: Motion.expressive
        }
    }
}
