import QtQuick

// Sahifa bloklari ketma-ket pastdan sirg'alib kiradi
Item {
    id: st
    visible: false
    property var running: []

    function run(page, base) {
        // oldingi harakat tugatiladi, shunda asl shaffoflik saqlanib qoladi
        for (const a of running.slice()) { a.complete() }
        running = []
        if (!page) return
        let i = 0
        for (const child of page.children) {
            if (!child.visible || child.height <= 0) continue
            const a = enter.createObject(st, { item: child, end: child.opacity > 0.05 ? child.opacity : 1, wait: (base + Math.min(i, 8) * 40) / Prefs.speed })
            running.push(a)
            a.start()
            i++
        }
    }

    Component {
        id: enter
        SequentialAnimation {
            id: seq
            property Item item
            property real end: 1
            property int wait
            property Translate shift: Translate {}
            property real f: 0
            // Binding vaqtincha ustidan yozadi va oxirida asl bog'lanishni qaytaradi
            property Binding fade: Binding {
                target: seq.item; property: "opacity"; value: seq.f * seq.end
                when: seq.item !== null
                restoreMode: Binding.RestoreBindingOrValue
            }
            onStarted: { shift.y = 18; item.transform.push(shift) }
            onFinished: { st.running = st.running.filter(x => x !== seq); seq.item = null; seq.destroy() }
            PauseAnimation { duration: seq.wait }
            ParallelAnimation {
                Anim { target: seq; property: "f"; from: 0; to: 1; duration: Motion.mediumMs }
                Anim { target: seq.shift; property: "y"; to: 0; duration: Motion.longMs; easing.bezierCurve: Motion.decelerate }
            }
        }
    }
}
