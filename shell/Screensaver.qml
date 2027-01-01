import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Omarchy uslubidagi screensaver: belgili yozuv + tasodifiy effektlar
Scope {
    id: ss
    property bool active: false
    property string custom: ""   // o'z rasmingiz: ~/.config/screensaver.txt

    readonly property var glyphs: ({
        C: ["01111","10000","10000","10000","01111"], H: ["10001","10001","11111","10001","10001"],
        E: ["11111","10000","11110","10000","11111"], S: ["01111","10000","01110","00001","11110"],
        N: ["10001","11001","10101","10011","10001"], O: ["01110","10001","10001","10001","01110"],
        K: ["10010","10100","11000","10100","10010"]
    })
    function block(word) {
        return [0, 1, 2, 3, 4].map(r => word.split("").map(ch =>
            glyphs[ch][r].replace(/1/g, "██").replace(/0/g, "  ")).join("  "))
    }
    readonly property var lines: custom.trim() ? custom.replace(/\s+$/, "").split("\n") : block("CHESNOK")

    function show() { file.reload(); active = true }
    function hide() { active = false }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.config/screensaver.txt"
        printErrors: false
        onLoaded: ss.custom = text()
        onLoadFailed: ss.custom = ""
    }
    // qs -c chesnok-shell ipc call screensaver toggle
    IpcHandler {
        target: "screensaver"
        function toggle(): void { ss.active ? ss.hide() : ss.show() }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: ss.active
            anchors { top: true; bottom: true; left: true; right: true }
            color: "#000000"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-screensaver"
            WlrLayershell.keyboardFocus: ss.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Canvas {
                id: canvas
                anchors.fill: parent
                focus: true
                Keys.onPressed: ss.hide()

                readonly property var effects: ["decrypt", "rain", "expand", "scatter", "slide", "beam", "burn"]
                property string effect: "decrypt"
                property real clock: 0      // effekt boshidan o'tgan vaqt (s)
                property var cells: []
                property int cols: 1

                function next() {
                    const list = []
                    cols = Math.max(...ss.lines.map(l => l.length), 1)
                    ss.lines.forEach((l, y) => {
                        for (let x = 0; x < l.length; x++)
                            if (l[x] !== " ") list.push({ ch: l[x], x: x, y: y, a: Math.random(), b: Math.random() })
                    })
                    cells = list
                    const others = effects.filter(e => e !== effect)
                    effect = others[Math.floor(Math.random() * others.length)]
                    clock = 0
                }

                Connections { target: ss; function onActiveChanged() { if (ss.active) { canvas.next(); canvas.forceActiveFocus() } } }
                Timer {
                    interval: 33; repeat: true; running: ss.active
                    onTriggered: {
                        canvas.clock += 0.033
                        if (canvas.clock > 10) canvas.next()
                        // yozuv qimirlamayotgan paytda qayta chizilmaydi
                        const c = canvas.clock, cols = canvas.cols
                        const shine = c >= 5 && (c - 5) * cols * 0.6 <= cols * 1.05 + ss.lines.length * 2 + 3
                        if (c <= 4.1 || shine || c >= 9) canvas.requestPaint()
                    }
                }

                onPaint: {
                    const c = getContext("2d")
                    c.reset()
                    const rows = ss.lines.length
                    const size = Math.min(width * 0.8 / (cols * 0.6), height * 0.6 / (rows * 1.1))
                    const cw = size * 0.6, lh = size * 1.1
                    const left = (width - cols * cw) / 2, top = (height - rows * lh) / 2
                    c.font = Math.floor(size) + "px monospace"
                    c.textBaseline = "top"
                    const grad = c.createLinearGradient(left, top, left + cols * cw, top + rows * lh)
                    grad.addColorStop(0, Theme.accent)
                    grad.addColorStop(1, "#ffffff")

                    const t = Math.min(1, clock / 4)          // yig'ilish: 4 s
                    const fade = clock > 9 ? Math.max(0, 10 - clock) : 1
                    const noise = "!<>-_\\/[]{}=+*^?#%&$@01"
                    const rnd = () => noise[Math.floor(Math.random() * noise.length)]

                    for (const k of cells) {
                        let x = left + k.x * cw, y = top + k.y * lh, ch = k.ch, style = grad, alpha = fade
                        // har bir belgining o'z kechikishi bilan 0..1
                        const q = Math.max(0, Math.min(1, (t - k.a * 0.5) / 0.5))
                        const e = 1 - Math.pow(1 - q, 3)
                        if (effect === "decrypt") {
                            if (t < 0.2 + k.a * 0.8) { ch = rnd(); style = Theme.accent; alpha *= 0.55 }
                        } else if (effect === "rain") {
                            y = -lh + (y + lh) * q * q
                            if (q < 1) style = "#ffffff"
                        } else if (effect === "expand") {
                            x = width / 2 + (x - width / 2) * e
                            y = height / 2 + (y - height / 2) * e
                            alpha *= q
                        } else if (effect === "scatter") {
                            x = k.a * width + (x - k.a * width) * e
                            y = k.b * height + (y - k.b * height) * e
                        } else if (effect === "slide") {
                            const from = k.y % 2 ? width : -cw
                            const s = 1 - Math.pow(1 - Math.max(0, Math.min(1, t * 1.4 - k.y / rows * 0.4)), 3)
                            x = from + (x - from) * s
                        } else if (effect === "beam") {
                            const d = t * (cols + 8) - k.x
                            if (d < 0) continue
                            if (d < 4 && t < 1) style = "#ffffff"
                        } else if (effect === "burn") {
                            const d = t * 1.3 - ((rows - k.y) / rows * 0.7 + k.a * 0.3)
                            if (d < 0) { alpha *= 0.12 }
                            else if (d < 0.08) { style = "#fff3b0"; ch = "▓" }
                            else if (d < 0.18) { style = "#ff7a30"; ch = "▒" }
                        }
                        // tayyor bo'lgach ustidan yorug'lik o'tadi
                        if (clock > 5 && Math.abs(k.x + k.y * 2 - (clock - 5) * cols * 0.6) < 3) style = "#ffffff"
                        c.globalAlpha = alpha
                        c.fillStyle = style
                        c.fillText(ch, x, y)
                    }
                }

                // sichqoncha qimirlasa yopiladi (ochilgandagi soxta hodisa hisoblanmaydi)
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.AllButtons
                    cursorShape: Qt.BlankCursor
                    property point start: Qt.point(-1, -1)
                    onPositionChanged: (m) => {
                        if (start.x < 0) start = Qt.point(m.x, m.y)
                        else if (Math.hypot(m.x - start.x, m.y - start.y) > 12) ss.hide()
                    }
                    onPressed: ss.hide()
                    onWheel: ss.hide()
                    id: mouse
                    Connections { target: ss; function onActiveChanged() { mouse.start = Qt.point(-1, -1) } }
                }
            }
        }
    }
}
