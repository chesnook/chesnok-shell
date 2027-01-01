import QtQuick

// Material 3 panel: pill'lar markazdan ketma-ket sirg'alib chiqadi
Item {
    id: bar
    property bool expanded: false
    property color color: "#1b1b21"
    property Item center
    property var leftDrops: []   // markazga yaqinidan boshlab
    property var rightDrops: []
    property real dropHeight: 42
    property real gap: 8

    // pill'ning yoyiq holatdagi yakuniy markazi (animatsiyaga bog'liq emas):
    // oynalar shu nuqtadan chiqadi, panel hali yig'iq bo'lsa ham
    function restX(d) {
        if (!center || d === center) return width / 2
        for (const [chain, side] of [[leftDrops, -1], [rightDrops, 1]]) {
            let cx = width / 2, half = center.contentWidth / 2
            for (const x of chain) {
                cx += side * (half + gap + x.contentWidth / 2)
                half = x.contentWidth / 2
                if (x === d) return cx
            }
        }
        return width / 2
    }

    function apply() {
        for (const chain of [leftDrops, rightDrops])
            chain.forEach((d, i) => {
                d.delay = (expanded ? i : chain.length - 1 - i) * 25 / Prefs.speed
                d.shown = expanded
            })
    }

    function place(d, cx, w) {
        d.width = w
        d.height = dropHeight
        d.x = cx - w / 2
        d.y = (height - dropHeight) / 2
    }

    function chainLayout(chain, side) {
        let cx = width / 2, half = center.contentWidth / 2
        chain.forEach((d, i) => {
            const w = dropHeight + (d.contentWidth - dropHeight) * d.p
            cx += side * (half + gap + w / 2) * d.p
            half = w / 2
            place(d, cx, w)
            d.z = chain.length - i
            d.visible = d.p > 0.01
            d.enabled = d.p > 0.9
            d.opacity = Math.max(0, Math.min(1, (d.p - 0.3) / 0.5))
        })
    }

    function relayout() {
        if (!center) return
        place(center, width / 2, center.contentWidth)
        center.z = 100
        chainLayout(leftDrops, -1)
        chainLayout(rightDrops, 1)
    }

    onExpandedChanged: apply()
    onWidthChanged: relayout()
    onHeightChanged: relayout()
    Component.onCompleted: {
        for (const d of leftDrops.concat(rightDrops, [center])) {
            d.surface = Qt.binding(() => bar.color)
            d.contentWidthChanged.connect(relayout)
            d.pChanged.connect(relayout)
        }
        apply()
        relayout()
    }
}
