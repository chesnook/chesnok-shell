import QtQuick

// Material 3 container transform: (sx, sy) dagi manbadan kartaga aylanadi
Item {
    id: s
    default property alias content: body.data
    readonly property alias area: holder

    property bool open: false
    property color cardColor: "#1b1b21"
    property color srcColor: cardColor
    property bool srcStays: false     // uzilgandan keyin manba qoladimi
    property string srcIcon: ""
    property color srcIconColor: "white"
    property bool srcRight: false     // manba o'ng burchakdami

    property real sx: 0               // manba markazi va radiusi
    property real sy: 0
    property real sr: 26
    property real tx: 0               // kartaning yakuniy joyi
    property real ty: 0
    property real tw: 440
    property real th: 400
    property real cardRadius: Prefs.radius
    // foydalanuvchi tanlagan kattalik, ekranga sig'adigan darajada
    readonly property real zoom: Math.max(0.5, Math.min(Prefs.zoom, (height - 50) / Math.max(1, th), (width - 12) / Math.max(1, tw)))

    readonly property bool alive: open || p > 0.01
    property real p: 0

    property real w: tw
    Behavior on w { enabled: s.open && s.p > 0.5; Anim {} }
    property real h: th
    Behavior on h { Anim {} }
    Behavior on sx { enabled: s.open && s.p > 0.5; Anim {} }
    Behavior on tx { enabled: s.open && s.p > 0.5; Anim {} }

    function run() {
        motion.stop()
        motion.to = open ? 1 : 0
        motion.duration = open ? Motion.panelInMs : Motion.panelOutMs
        motion.easing.bezierCurve = Motion.panel
        motion.start()
    }
    function fadeThrough() { if (p > 0.5) through.restart() }
    function replay() { p = 0; run() }
    onOpenChanged: run()
    Component.onCompleted: if (open) run()
    Anim { id: motion; target: s; property: "p" }

    function clamp(x, a, b) { return Math.max(a, Math.min(b, x)) }
    function mix(a, b) { return a + (b - a) * p }

    // yakuniy joy: pastdagi oynalar yuqoriga, yuqoridagilar pastga o'sadi
    readonly property real endW: w * zoom
    readonly property real endH: h * zoom
    readonly property real endX: clamp(tx + tw / 2 - endW / 2, 6, Math.max(6, width - endW - 6))
    readonly property real endY: sy > height / 2 ? ty - th * (zoom - 1) : ty

    // manba qoladigan burchak tugmalari
    Rectangle {
        visible: s.srcStays && s.p > 0.01
        x: s.sx - s.sr; y: s.sy - s.sr
        width: s.sr * 2; height: s.sr * 2; radius: s.sr
        color: s.srcColor
        Text {
            visible: s.srcIcon !== ""
            text: s.srcIcon
            color: s.srcIconColor
            font.family: "Symbols Nerd Font"; font.pixelSize: 16
            x: s.srcRight ? s.sr - width - 7 : s.sr + 7; y: s.sr - height - 6
        }
    }

    Rectangle {
        id: card
        visible: s.p > 0.01
        width: s.mix(s.sr * 2, s.endW)
        height: s.mix(s.sr * 2, s.endH)
        x: s.mix(s.sx, s.endX + s.endW / 2) - width / 2
        y: s.mix(s.sy, s.endY + s.endH / 2) - height / 2
        radius: Math.min(s.mix(s.sr, s.cardRadius), width / 2, height / 2)
        // Qt.tint shaffoflikni yo'qotadi, shuning uchun alpha alohida beriladi
        readonly property real t: s.clamp(s.p * 2.5, 0, 1)
        color: Qt.alpha(Qt.tint(s.srcColor, Qt.alpha(s.cardColor, t)), 1 - (1 - s.cardColor.a) * t)
        opacity: s.clamp(s.p * 3, 0, 1)
        clip: true
        Item {
            id: holder
            x: (card.width - width) / 2
            y: (card.height - height) / 2
            width: s.tw
            height: s.h
            scale: s.zoom * (0.96 + 0.04 * s.p)
            opacity: s.clamp((s.p - 0.45) / 0.5, 0, 1)
            enabled: s.open
            MouseArea { anchors.fill: parent }   // ichidagi bosish yopmaydi
            Item { id: body; anchors.fill: parent }
            OpacityAnimator { id: through; target: body; from: 0; to: 1; duration: Motion.mediumMs }
        }
    }
}
