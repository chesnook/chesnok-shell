import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Tizim monitori. Faqat ko'rinib turgan paytda o'lchaydi
ColumnLayout {
    id: sys
    property bool shown: false
    signal back()
    spacing: 8

    property var history: []          // protsessor yuklamasi, 0..1
    property var prev: null
    property real ramUsed: 0
    property real ramTotal: 0
    property real diskUsed: 0
    property real diskTotal: 0
    property real temp: 0
    property real uptime: 0
    property var procs: []

    readonly property real cpu: history.length ? history[history.length - 1] : 0
    function gb(kb) { return (kb / 1048576).toFixed(1) }

    function readCpu(text) {
        const f = text.split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number)
        const total = f.reduce((a, b) => a + b, 0), idle = f[3] + f[4]
        if (prev && total > prev.total)
            history = history.concat([Math.max(0, Math.min(1, 1 - (idle - prev.idle) / (total - prev.total)))]).slice(-60)
        prev = { total: total, idle: idle }
    }
    function readMem(text) {
        const kb = k => Number((text.match(new RegExp(k + ":\\s+(\\d+)")) || [0, 0])[1])
        ramTotal = kb("MemTotal"); ramUsed = ramTotal - kb("MemAvailable")
    }
    function readInfo(text) {
        const list = []
        for (const line of text.trim().split("\n")) {
            const f = line.trim().split(" ")
            if (f[0] === "temp") temp = Number(f[1]) / 1000
            else if (f[0] === "disk") { diskUsed = Number(f[1]); diskTotal = Number(f[2]) }
            else if (f[0] === "up") uptime = Number(f[1])
            else if (f[0] === "proc") list.push({ kb: Number(f[1]), name: f.slice(2).join(" ") })
        }
        procs = list
    }

    onShownChanged: if (shown) { history = []; prev = null }
    FileView { id: stat; path: "/proc/stat"; onLoaded: sys.readCpu(text()) }
    FileView { id: mem; path: "/proc/meminfo"; onLoaded: sys.readMem(text()) }
    Process {
        id: info
        command: ["sh", "-c", `
            z=$(grep -lx x86_pkg_temp /sys/class/thermal/thermal_zone*/type 2>/dev/null | head -n1)
            z=\${z:-/sys/class/thermal/thermal_zone0/type}
            t=$(cat "\${z%/type}/temp" 2>/dev/null) && echo "temp $t"
            df -kP / | awk 'NR==2 {print "disk", $3, $2}'
            awk '{print "up", int($1)}' /proc/uptime
            ps -eo rss=,comm= | awk '{r=$1; $1=""; s[substr($0,2)]+=r} END {for (n in s) print s[n], n}' | sort -rn | head -n 3 | sed 's/^/proc /'
        `]
        stdout: StdioCollector { onStreamFinished: sys.readInfo(text) }
    }
    Timer {
        interval: 1000; repeat: true; triggeredOnStart: true; running: sys.shown
        onTriggered: { stat.reload(); mem.reload() }
    }
    Timer {
        interval: 5000; repeat: true; triggeredOnStart: true; running: sys.shown
        onTriggered: info.running = true
    }

    component Meter: Rectangle {
        id: meter
        property string title
        property string value
        property real part: 0
        Layout.fillWidth: true
        implicitHeight: 54; radius: 22
        color: Theme.container
        Rectangle {
            height: parent.height; radius: 22
            width: Math.max(height, parent.width * Math.max(0, Math.min(1, meter.part)))
            color: Theme.hover
        }
        Text { x: 18; anchors.verticalCenter: parent.verticalCenter; text: meter.title; color: Theme.text; font.pixelSize: 14 }
        Text { anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
            text: meter.value; color: Theme.text; font.pixelSize: 13 }
    }

    RowLayout {
        spacing: 10
        M3IconButton { icon: "\udb80\udc4d"; onClicked: sys.back() }
        Text { text: Tr.t("Tizim"); color: Theme.text; font.pixelSize: 16; Layout.fillWidth: true }
        Text {
            text: Tr.t("Ishlash vaqti: ") + Math.floor(sys.uptime / 3600) + ":" + String(Math.floor(sys.uptime / 60) % 60).padStart(2, "0")
            color: Theme.text; opacity: 0.6; font.pixelSize: 12; Layout.rightMargin: 6
        }
    }

    // protsessor grafigi (oxirgi 60 soniya)
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 100; radius: 22
        color: Theme.container
        Text { x: 18; y: 12; text: Tr.t("Protsessor"); color: Theme.text; font.pixelSize: 14 }
        Text {
            anchors { right: parent.right; rightMargin: 18 }
            y: 12
            text: Math.round(sys.cpu * 100) + "%" + (sys.temp > 0 ? "  ·  " + Math.round(sys.temp) + "°C" : "")
            color: Theme.text; font.pixelSize: 13
        }
        Canvas {
            id: graph
            anchors { fill: parent; leftMargin: 18; rightMargin: 18; topMargin: 40; bottomMargin: 12 }
            property var values: sys.history
            property color ink: Theme.accent
            onValuesChanged: requestPaint()
            onInkChanged: requestPaint()
            onPaint: {
                const c = getContext("2d")
                c.reset()
                if (values.length < 2) return
                const step = width / 59, x0 = width - (values.length - 1) * step
                c.lineWidth = 2.5
                c.lineJoin = "round"
                c.strokeStyle = ink
                c.beginPath()
                values.forEach((v, i) => {
                    const x = x0 + i * step, y = height - 2 - v * (height - 4)
                    if (i) c.lineTo(x, y); else c.moveTo(x, y)
                })
                c.stroke()
            }
        }
    }

    Meter {
        title: Tr.t("Xotira"); part: sys.ramTotal ? sys.ramUsed / sys.ramTotal : 0
        value: sys.gb(sys.ramUsed) + " / " + sys.gb(sys.ramTotal) + " Gi"
    }
    Meter {
        title: Tr.t("Disk"); part: sys.diskTotal ? sys.diskUsed / sys.diskTotal : 0
        value: sys.gb(sys.diskUsed) + " / " + sys.gb(sys.diskTotal) + " Gi"
    }

    Text { text: Tr.t("Ko'p xotira olayotganlar"); color: Theme.text; opacity: 0.6; font.pixelSize: 12; Layout.leftMargin: 6; Layout.topMargin: 4 }
    Repeater {
        model: sys.procs
        delegate: RowLayout {
            required property var modelData
            Layout.leftMargin: 18; Layout.rightMargin: 18
            Text { text: modelData.name; textFormat: Text.PlainText; elide: Text.ElideRight; color: Theme.text; font.pixelSize: 13; Layout.fillWidth: true }
            Text { text: Math.round(modelData.kb / 1024) + " MB"; color: Theme.text; opacity: 0.8; font.pixelSize: 13 }
        }
    }
}
