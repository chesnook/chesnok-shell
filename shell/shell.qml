//@ pragma UseQApplication
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import "search.js" as Search
import "calc.js" as Calc

ShellRoot {
    id: root

    // Bitta holat: "" = yopiq, "quick" = sozlamalar, "net" = tarmoqlar
    property string page: ""
    // yuqori paneldagi tugma: o'z panelini yopadi, aks holda ochadi
    function toggle(p) {
        const same = page === p || (p === "quick" && page === "bt")
        // sozlamalar va fon rasmi batareya tugmasidan chiqadi: u ham ularni yopadi
        const child = p === "quick" && (settings.open || wallpapers.open)
        closeOverlays()
        page = same || child ? "" : p   // bitta o'zlashtirish: panellar silliq almashadi
    }
    function closeAll() {
        closeOverlays()
        page = ""
    }
    function closeOverlays() {
        launcher = false
        themes = false
        clip.open = false
        emoji.open = false
        keys.open = false
        wallpapers.open = false
        settings.open = false
    }
    // ochilganda ichki elementlar to'lqin bo'lib silkinadi
    signal splashPanel(Item area)
    signal splashMenu(Item area)
    signal splashThemes(Item area)

    // ---------- OSD holati ----------
    property bool osdOpen: false
    property string osdIcon: ""
    property real osdValue: 0
    property bool osdReady: false
    Timer { interval: 2000; running: true; onTriggered: root.osdReady = true }  // ishga tushishda chiqmasin
    Timer { id: osdHide; interval: 1500; onTriggered: root.osdOpen = false }
    function showOsd(icon, value) {
        if (!osdReady || page !== "") return
        osdIcon = icon; osdValue = value; osdOpen = true
        osdHide.restart()
    }
    function showVolume() {
        const a = sink?.audio
        if (a) showOsd(a.muted ? "\udb81\udd81" : "\udb81\udd7e", a.volume)
    }
    Connections {
        target: root.sink?.audio ?? null
        function onVolumeChanged() { root.showVolume() }
        function onMutedChanged() { root.showVolume() }
    }

    Connections {
        target: root.mic?.audio ?? null
        function onMutedChanged() {
            const a = root.mic.audio
            root.showOsd(a.muted ? "\udb80\udf6d" : "\udb80\udf6c", a.muted ? 0 : a.volume)
        }
    }

    // yorqinlik: /sys faylini tez-tez o'qiymiz
    property string blDir: ""
    property real blMax: 0
    property int blLast: -1
    Process {
        running: true
        command: ["sh", "-c", "for d in /sys/class/backlight/*; do echo \"$d $(cat $d/max_brightness)\"; break; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [dir, max] = text.trim().split(" ")
                if (Number(max) > 0) { root.blMax = Number(max); root.blDir = dir }
            }
        }
    }
    FileView {
        id: blFile
        path: root.blDir ? root.blDir + "/brightness" : ""
        printErrors: false
        onLoaded: {
            const n = parseInt(text())
            if (isNaN(n) || n === root.blLast) return
            const first = root.blLast < 0
            root.blLast = n
            root.brightness = n / root.blMax
            if (!first) root.showOsd("\udb80\udcdf", n / root.blMax)
        }
    }
    Process {
        running: root.blDir !== ""
        command: ["stdbuf", "-oL", "udevadm", "monitor", "--udev", "--subsystem-match=backlight"]
        stdout: SplitParser { onRead: blFile.reload() }
    }

    function setBrightness(v) {
        brightness = Math.max(0.05, Math.min(1, v))
        if (!blWrite.running) blWrite.start()
    }
    // slayder surilganda har piksel uchun alohida jarayon ochilmasin
    Timer { id: blWrite; interval: 60; onTriggered: Quickshell.execDetached(["brightnessctl", "set", Math.round(root.brightness * 100) + "%"]) }
    function changeVolume(step) {
        const a = sink?.audio
        if (!a) return
        a.muted = false
        a.volume = Math.max(0, Math.min(1, a.volume + step * 0.05))
    }

    // ---------- Power menu holati ----------
    property bool power: false
    property int powerIndex: 0
    property int powerAsk: -1     // tasdiq kutayotgan tugma
    readonly property var powerItems: [
        { icon: "\uf023", name: "Qulflash", ask: false, run: () => lockScreen.lock() },
        { icon: "\uf186", name: "Uyqu", ask: false, run: () => lockScreen.lockAndSuspend() },
        { icon: "\uf011", name: "O'chirish", ask: true, cmd: ["loginctl", "poweroff"] },
        { icon: "\uf021", name: "Qayta yuklash", ask: true, cmd: ["loginctl", "reboot"] },
        { icon: "\uf08b", name: "Chiqish", ask: true, cmd: ["niri", "msg", "action", "quit", "--skip-confirmation"] }
    ]
    onPowerChanged: {
        powerAsk = -1; powerIndex = 0
        if (power) { launcher = false; themes = false; page = "" }
    }
    function powerTap(i) {
        const item = powerItems[i]
        powerIndex = i
        if (item.ask && powerAsk !== i) { powerAsk = i; return }
        power = false
        if (item.run) item.run()
        else Quickshell.execDetached(item.cmd)
    }
    function powerMove(step) { powerIndex = (powerIndex + step + 5) % 5; powerAsk = -1 }
    // klaviaturaga: qs ipc call power toggle
    IpcHandler {
        target: "power"
        function toggle(): void { root.power = !root.power }
    }
    IpcHandler {
        target: "launcher"
        function toggle(): void { root.launcher = !root.launcher }
    }
    IpcHandler {
        target: "theme"
        function toggle(): void { root.themes = !root.themes }
    }

    Lock { id: lockScreen }
    IpcHandler {
        target: "shot"
        function region(): void { Quickshell.execDetached(["sh", Quickshell.shellPath("shot.sh"), "region"]) }
    }
    Clip { id: clip }
    Wallpapers { id: wallpapers; originX: root.quickX; barH: root.barH }
    Recorder { id: recorder }
    readonly property var rec: recorder
    Battery {}
    Emoji { id: emoji }
    KeyList { id: keys }
    SettingsPanel { id: settings; originX: root.quickX; barH: root.barH
        onOpenChanged: if (open) { root.page = ""; root.launcher = false; root.themes = false }
        onThemesRequested: root.themes = true
        onHistoryCleared: { root.usage = ({}); usageFile.setText("{}") }
    }
    Screensaver { id: screenSaver }
    Idle { id: idleCtl; saver: screenSaver; locker: lockScreen }

    function screenshot(action) {
        page = ""
        shotDelay.action = action
        shotDelay.restart()
    }
    // panel rasmga tushib qolmasin
    Timer { id: shotDelay; property string action; interval: 600; onTriggered: Quickshell.execDetached(["sh", Quickshell.shellPath("shot.sh"), action === "screenshot" ? "region" : "screen"]) }
    Notifs { id: notifs; quiet: root.page === "notif" }

    property bool themes: false
    onThemesChanged: if (themes) { launcher = false; page = ""; Qt.callLater(() => root.splashThemes(themeSplash.area)) }

    onPageChanged: {
        if (page !== "") themes = false
        if (page !== "") Qt.callLater(() => { root.splashPanel(panelSplash.area); panelSplash.enterPage() })
        askSsid = ""; netError = ""
        if (page === "cal") calPage.reset()
        if (page !== "") refresh()
        if (page === "net") { run(listProc); run(dnsProc) }
        if (page === "bt") run(btList)
    }

    property var workspaces: []
    property date now: new Date()
    property string load: ""
    property string mem: ""
    property var devices: []
    property var networks: []
    property var saved: []
    property bool wifiOn: false
    property bool btOn: false
    property bool nightOn: false
    property string profile: ""
    property real brightness: 0.5
    property string askSsid: ""
    property string netError: ""

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [root.sink, root.mic].filter(o => o) }

    readonly property var bat: UPower.displayDevice
    readonly property string batText: bat && bat.isLaptopBattery ? Math.round(bat.percentage * 100) + "%" : ""

    readonly property var active: devices.find(d => d.type === "ethernet" && d.state === "connected")
        || devices.find(d => d.type === "wifi" && d.state === "connected") || null
    readonly property string netName: active ? active.con : Tr.t("Ulanmagan")
    readonly property string netIcon: active && active.type === "ethernet" ? "\udb80\ude00" : "\udb81\udda9"

    readonly property string batTime: {
        const s = !bat ? 0 : UPower.onBattery ? bat.timeToEmpty : bat.timeToFull
        if (!(s > 60)) return ""
        const m = Math.round(s / 60)
        return "  ·  " + Math.floor(m / 60) + ":" + String(m % 60).padStart(2, "0") + " "
            + Tr.t(UPower.onBattery ? "qoldi" : "to'lguncha")
    }

    function run(p) { if (!p.running) p.running = true }
    function refresh() { run(devProc); run(stateProc) }
    function act(cmd) { Quickshell.execDetached(cmd); later.restart() }
    Timer { id: later; interval: 1500; onTriggered: root.refresh() }

    // nmcli -t ":" belgisini "\:" qilib beradi
    function fields(line) {
        return line.replace(/\\:/g, "\u0001").split(":").map(s => s.replace(/\u0001/g, ":").replace(/\\\\/g, "\\"))
    }

    // niri hodisalari: workspace o'zgarishi darhol keladi
    Process {
        id: wsStream
        running: true
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: (line) => {
                const e = JSON.parse(line)
                if (e.WorkspacesChanged)
                    root.workspaces = e.WorkspacesChanged.workspaces.sort((a, b) => a.idx - b.idx)
                else if (e.WorkspaceActivated) {
                    const { id, focused } = e.WorkspaceActivated
                    const out = root.workspaces.find(w => w.id === id)?.output
                    root.workspaces = root.workspaces.map(w => Object.assign({}, w, {
                        is_active: w.output === out ? w.id === id : w.is_active,
                        is_focused: focused ? w.id === id : w.is_focused
                    }))
                }
            }
        }
    }
    FileView { id: loadFile; path: "/proc/loadavg"; onLoaded: root.load = text().split(" ")[0] }
    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            const kb = k => Number(text().match(new RegExp(k + ":\\s+(\\d+)"))[1])
            root.mem = ((kb("MemTotal") - kb("MemAvailable")) / 1048576).toFixed(1) + "Gi"
        }
    }
    // tarmoq: faqat o'zgarish bo'lganda
    Process {
        running: true
        command: ["stdbuf", "-oL", "nmcli", "monitor"]
        stdout: SplitParser { onRead: netLater.restart() }
    }
    Timer { id: netLater; interval: 500; running: true; onTriggered: root.run(devProc) }
    Process {
        id: devProc
        command: ["env", "LC_ALL=C.UTF-8", "nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "dev"]
        stdout: StdioCollector {
            onStreamFinished: root.devices = text.trim().split("\n").map(l => root.fields(l))
                .filter(f => f[1] === "ethernet" || f[1] === "wifi")
                .map(f => ({ dev: f[0], type: f[1], state: f[2], con: f[3] }))
        }
    }
    Process {
        id: stateProc
        command: ["sh", "-c", "echo \"wifi=$(LC_ALL=C nmcli radio wifi)\"; timeout 1 bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo bt=1; pgrep -x wlsunset >/dev/null && echo night=1; echo \"profile=$(powerprofilesctl get 2>/dev/null)\"; echo \"bright=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = {}
                text.trim().split("\n").forEach(l => { const [k, v] = l.split("="); s[k] = v })
                root.wifiOn = s.wifi === "enabled"
                root.btOn = s.bt === "1"
                root.nightOn = s.night === "1"
                root.profile = s.profile || ""
                if (s.bright) root.brightness = Number(s.bright) / 100
            }
        }
    }
    Process {
        id: listProc
        command: ["sh", "-c", "LC_ALL=C.UTF-8 nmcli -t -f NAME con show; echo ---; LC_ALL=C.UTF-8 nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan yes"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [names, list] = text.split("---\n")
                root.saved = names.split("\n").map(l => root.fields(l)[0])
                const best = {}
                ;(list || "").split("\n").forEach(l => {
                    const f = root.fields(l)
                    if (f.length < 4 || !f[3]) return
                    const n = { ssid: f[3], used: f[0] === "*", signal: Number(f[1]), secure: f[2] !== "" && f[2] !== "--" }
                    const old = best[n.ssid]
                    if (!old || n.used || (!old.used && n.signal > old.signal)) best[n.ssid] = n
                })
                root.networks = Object.values(best).sort((a, b) => (b.used - a.used) || (b.signal - a.signal))
            }
        }
    }
    Process {
        id: connectProc
        property string ssid: ""
        onExited: (code) => {
            if (code !== 0) { root.askSsid = ssid; root.netError = Tr.t("Ulanib bo'lmadi. Parolni tekshiring.") }
            else { root.askSsid = ""; root.netError = "" }
            root.refresh(); root.run(listProc)
        }
    }

    property string actError: ""
    property var btDevices: []
    property string dns: ""

    component Cmd: Process {
        id: cmd
        signal done(string error)
        stderr: StdioCollector { id: err }
        stdout: StdioCollector { id: out }
        onExited: (code) => cmd.done(code === 0 ? "" : Tr.t("Bajarilmadi: ") + (err.text || out.text || Tr.t("vaqt tugadi")).trim().split("\n").pop())
        function go(c) { if (!running) { command = c; running = true } }
    }
    function finished(error) {
        actError = error
        refresh()
        if (page === "bt") run(btList)
        if (page === "net") run(dnsProc)
    }
    Cmd { id: btCmd; onDone: (e) => root.finished(e) }
    Cmd { id: pwCmd; onDone: (e) => root.finished(e) }
    Cmd { id: dnsCmd; onDone: (e) => root.finished(e) }

    function toggleBt() {
        if (btCmd.running) return
        btOn = !btOn
        btCmd.go(["sh", "-c", btOn ? "rfkill unblock bluetooth; sleep 0.3; timeout 5 bluetoothctl power on" : "timeout 5 bluetoothctl power off"])
    }
    function setProfile(name) {
        if (pwCmd.running) return
        profile = name
        pwCmd.go(["timeout", "5", "powerprofilesctl", "set", name])
    }
    function btTap(d) {
        btCmd.go(["sh", "-c", d.on ? "timeout 8 bluetoothctl disconnect \"$1\""
            : "timeout 25 bluetoothctl --agent NoInputNoOutput pair \"$1\"; bluetoothctl trust \"$1\"; timeout 15 bluetoothctl connect \"$1\"", "sh", d.mac])
    }
    Process {
        id: btList
        command: ["sh", "-c", "c=$(timeout 2 bluetoothctl devices Connected); timeout 2 bluetoothctl devices | while read -r _ mac name; do case \"$c\" in *\"$mac\"*) s=1;; *) s=0;; esac; echo \"$s $mac $name\"; done"]
        stdout: StdioCollector {
            onStreamFinished: root.btDevices = text.trim().split("\n").filter(l => l).map(l => {
                const f = l.split(" ")
                return { on: f[0] === "1", mac: f[1], name: f.slice(2).join(" ") }
            }).sort((a, b) => b.on - a.on)
        }
    }
    Process { id: btScan; command: ["timeout", "12", "bluetoothctl", "--timeout", "10", "scan", "on"]; onExited: root.run(btList) }
    Timer { interval: 2000; repeat: true; running: btScan.running; onTriggered: root.run(btList) }

    Process {
        id: dnsProc
        command: ["sh", "-c", "nmcli -g ipv4.dns con show \"$1\"", "sh", root.active ? root.active.con : ""]
        stdout: StdioCollector { onStreamFinished: root.dns = text.trim().split(",")[0] }
    }
    function setDns(servers) {
        if (!active || dnsCmd.running) return
        dns = servers.split(" ")[0]
        dnsCmd.go(["sh", "-c", "nmcli con mod \"$1\" ipv4.dns \"$3\" ipv4.ignore-auto-dns \"$4\" ipv6.ignore-auto-dns \"$4\" && nmcli dev reapply \"$2\"",
            "sh", active.con, active.dev, servers, servers ? "yes" : "no"])
    }
    function toggleNight() {
        nightOn = !nightOn
        act(["sh", "-c", "pkill -x wlsunset || exec wlsunset -S 23:59 -s 00:00 -t 4500 -T 4501"])
    }

    function connectTo(n) {
        if (connectProc.running) return
        netError = ""
        if (n.used) return
        const known = saved.indexOf(n.ssid) >= 0
        if (!known && n.secure) { askSsid = n.ssid; return }
        connectProc.ssid = n.ssid
        connectProc.command = known ? ["nmcli", "con", "up", "id", n.ssid] : ["nmcli", "dev", "wifi", "connect", n.ssid]
        connectProc.running = true
    }
    function connectWithPassword(pass) {
        if (connectProc.running || !pass) return
        connectProc.ssid = askSsid
        connectProc.command = ["sh", "-c", "nmcli con delete id \"$1\" >/dev/null 2>&1; nmcli dev wifi connect \"$1\" password \"$2\"", "sh", askSsid, pass]
        connectProc.running = true
    }

    // ko'rsatilayotgan narsa faqat daqiqa: har soniyada barcha bog'lanishlar qayta hisoblanmasin
    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { const d = new Date(); if (Math.floor(d / 60000) !== Math.floor(root.now / 60000)) root.now = d }
    }
    // protsessor va xotira faqat panel yoyiq (ko'rinib turgan) paytda o'qiladi
    Timer { interval: 3000; running: bar.expanded; repeat: true; triggeredOnStart: true; onTriggered: { loadFile.reload(); memFile.reload() } }
    Timer { interval: 5000; running: ["quick", "net", "bt"].includes(root.page); repeat: true; onTriggered: root.refresh() }


    component Label: Text {
        color: Theme.text
        font.pixelSize: 15
        elide: Text.ElideRight
    }
    component Icon: Label {
        font.family: "Symbols Nerd Font"
        font.pixelSize: 19
        horizontalAlignment: Text.AlignHCenter
    }

    component Tile: Rectangle {
        id: tile
        transform: Jelly { id: tileJelly; item: tile }
        function pop(delay) { tileJelly.pop(delay) }
        Connections {
            target: root
            function onSplashPanel(area) {
                if (!tile.visible) return
                const at = tile.mapToItem(area, 0, 0)
                tile.pop(130 + Math.max(0, at.y) * 0.55 + Math.max(0, at.x) * 0.15)
            }
        }
        property string icon
        property string title
        property string sub
        property bool on: false
        signal clicked()
        signal more()
        readonly property color fg: on ? Theme.onAccent : Theme.text
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 80
        radius: on ? 22 : 34
        color: on ? Theme.accent : Theme.containerHigh
        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        Behavior on color { ColorAnimation { duration: 180 } }
        scale: tm.pressed ? 0.93 : 1
        Behavior on scale { Anim {} }
        MouseArea {
            id: tm
            cursorShape: Qt.PointingHandCursor
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => m.button === Qt.RightButton ? tile.more() : tile.clicked()
        }
        RowLayout {
            anchors { fill: parent; leftMargin: 18; rightMargin: 14 }
            spacing: 12
            Icon { text: tile.icon; color: tile.fg; font.pixelSize: 19; Layout.preferredWidth: 22 }
            Column {
                Layout.fillWidth: true
                Label { width: parent.width; text: tile.title; color: tile.fg; font.weight: Font.DemiBold }
                Label { width: parent.width; text: tile.sub; color: tile.fg; opacity: 0.8; font.pixelSize: 11; visible: text !== "" }
            }
        }
    }

    component Pill: Rectangle {
        id: pill
        transform: Jelly { id: pillJelly; item: pill }
        function pop(delay) { pillJelly.pop(delay) }
        Connections {
            target: root
            function onSplashPanel(area) {
                if (!pill.visible) return
                const at = pill.mapToItem(area, 0, 0)
                pill.pop(130 + Math.max(0, at.y) * 0.55 + Math.max(0, at.x) * 0.15)
            }
        }
        property string label
        property bool on: false
        signal clicked()
        implicitWidth: t.implicitWidth + 28
        implicitHeight: 40
        radius: pm.pressed ? 12 : 20
        color: on ? Theme.accent : Theme.containerHigh
        Behavior on radius { NumberAnimation { duration: 140 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        Behavior on color { ColorAnimation { duration: 180 } }
        Icon { id: t; anchors.centerIn: parent; text: pill.label; font.pixelSize: 15; color: pill.on ? Theme.onAccent : Theme.text }
        StateLayer { id: pm; ink: pill.on ? Theme.onAccent : Theme.text; onClicked: pill.clicked() }
    }

    // panellar qaysi moduldan tomib chiqishi (jonli koordinata)
    readonly property real barH: Math.round(56 * Prefs.barZoom)
    function dropX(d) { return pills.restX(d) * Prefs.barZoom }
    readonly property real clockX: dropX(clock)
    readonly property real netX: dropX(netDrop)
    readonly property real sysX: dropX(sysDrop)
    readonly property real quickX: dropX(batDrop)
    readonly property real trayX: dropX(trayDrop)

    // ---------- Yuqori panel ----------
    PanelWindow {
        id: bar
        anchors { top: true; left: true; right: true }
        implicitHeight: Math.round(56 * Prefs.barZoom)
        color: "transparent"
        WlrLayershell.namespace: "qs-bar"

        readonly property bool expanded: Prefs.barOpen || hover.hovered || linger.running || root.page !== "" || recorder.active

        Item {
            anchors.fill: parent
            HoverHandler { id: hover; onHoveredChanged: if (!hovered) linger.restart() }
            Timer { id: linger; interval: 500 }
            // panelning bo'sh joyi bosilsa hammasi yopiladi
            MouseArea { anchors.fill: parent; onClicked: root.closeAll() }

            PillBar {
                id: pills
                width: parent.width / Prefs.barZoom
                height: 56
                scale: Prefs.barZoom
                transformOrigin: Item.TopLeft
                expanded: bar.expanded
                color: Theme.surface
                center: clock
                leftDrops: [sysDrop, wsDrop]
                rightDrops: [netDrop, batDrop, trayDrop]

                Drop {
                    id: wsDrop
                    onTapped: root.closeAll()
                    contentWidth: wsRow.implicitWidth + 14
                    onScrolled: (step) => root.act(["niri", "msg", "action", step > 0 ? "focus-workspace-up" : "focus-workspace-down"])
                    Row {
                        id: wsRow
                        anchors.centerIn: parent
                        spacing: 4
                        Repeater {
                            model: root.workspaces
                            delegate: Rectangle {
                                required property var modelData
                                width: modelData.is_focused ? 44 : 30
                                height: 30
                                radius: 15
                                Behavior on width { Anim {} }
                                color: modelData.is_focused ? Theme.accent : modelData.is_active ? Theme.hover : "transparent"
                                Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                                Label { anchors.centerIn: parent; text: parent.modelData.idx; font.pixelSize: 14; color: parent.modelData.is_focused ? Theme.onAccent : Theme.text }
                                MouseArea { anchors.fill: parent; onClicked: { root.closeAll(); root.act(["niri", "msg", "action", "focus-workspace", String(parent.modelData.idx)]) } }
                            }
                        }
                    }
                }
                Drop {
                    id: sysDrop
                    contentWidth: sysDropText.implicitWidth + 30
                    onTapped: root.toggle("sys")
                    onAltTapped: { root.closeAll(); root.act(["foot", "-e", "top"]) }
                    Icon { id: sysDropText; anchors.centerIn: parent; font.pixelSize: 15; text: "\udb81\ude1a " + root.load + "   \udb80\udf5b " + root.mem }
                }
                Drop {
                    id: clock
                    // musiqa bo'lsa soat o'rnini pleyer egallaydi
                    contentWidth: music.active ? music.implicitWidth + 12 : clockText.implicitWidth + 30
                    onTapped: root.toggle(music.active ? "player" : "cal")
                    onScrolled: (step) => root.changeVolume(step)
                    onAltTapped: if (music.active) music.toggle()
                    Icon {
                        id: clockText
                        anchors.centerIn: parent
                        font.pixelSize: 15
                        text: Tr.date(root.now, Prefs.timeFormat + "  ddd dd")
                        opacity: music.active ? 0 : 1
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 180 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
                    }
                    Music {
                        id: music
                        anchors.centerIn: parent
                        opacity: active ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 180 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
                        onActiveChanged: {
                            if (!active && root.page === "player") root.page = ""
                        }
                    }
                }
                Drop {
                    id: netDrop
                    contentWidth: netDropText.implicitWidth + 30
                    onTapped: root.toggle("net")
                    Icon { id: netDropText; anchors.centerIn: parent; font.pixelSize: 15; text: root.netIcon + "  " + root.netName }
                }
                Drop {
                    id: batDrop
                    contentWidth: batDropText.implicitWidth + 30
                    onTapped: root.toggle("quick")
                    onScrolled: (step) => root.setBrightness(root.brightness + step * 0.05)
                    Icon { id: batDropText; anchors.centerIn: parent; font.pixelSize: 15; text: "\udb81\udc93" + (root.batText ? "  " + root.batText : "") }
                }
                Drop {
                    id: trayDrop
                    onTapped: root.closeAll()
                    contentWidth: trayRow.implicitWidth + 16
                    Row {
                        id: trayRow
                        anchors.centerIn: parent
                        spacing: 4
                        Repeater {
                            model: SystemTray.items
                            delegate: Item {
                                id: trayItem
                                required property var modelData
                                width: 30; height: 30
                                IconImage { anchors.centerIn: parent; implicitSize: 20; source: trayItem.modelData.icon }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                    onClicked: (m) => {
                                        const t = trayItem.modelData
                                        root.closeAll()
                                        if (m.button === Qt.MiddleButton) t.secondaryActivate()
                                        else if (m.button === Qt.LeftButton && !t.onlyMenu) t.activate()
                                        else if (t.hasMenu) {
                                            const p = trayItem.mapToItem(null, 0, trayItem.height + 6)
                                            t.display(bar, p.x, p.y)
                                        }
                                    }
                                }
                            }
                        }
                        // yozilayotgan payt: bosilsa to'xtaydi
                        Rectangle {
                            visible: recorder.active
                            width: recText.implicitWidth + 20; height: 30; radius: 15
                            color: Theme.error
                            Icon { id: recText; anchors.centerIn: parent; font.pixelSize: 13; color: Theme.onAccent; text: "\uf04d  " + recorder.time }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: recorder.stop() }
                        }
                        Rectangle {
                            width: 30; height: 30; radius: 15
                            color: root.page === "notif" ? Theme.accent : "transparent"
                            Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                            Icon {
                                anchors.centerIn: parent
                                font.pixelSize: 15
                                text: notifs.dnd ? "\udb80\udc9b" : "\udb80\udc9a"
                                color: root.page === "notif" ? Theme.onAccent : Theme.text
                                Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                            }
                            Rectangle {
                                x: 20; y: 3; width: 8; height: 8; radius: 4
                                color: Theme.error
                                visible: notifs.history.length > 0
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggle("notif") }
                        }
                    }
                }
            }
        }
    }

    // ---------- Quick panel (faqat ochiq paytda mavjud) ----------
    PanelWindow {
        visible: panelSplash.alive
        anchors { top: true; left: true; right: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region { item: hit }
        Item { id: hit; y: root.barH; width: parent.width; height: parent.height - y }
        WlrLayershell.namespace: "qs-panel"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.page !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.page = "" }

        Splash {
            id: panelSplash
            anchors.fill: parent
            open: root.page !== ""
            cardColor: Theme.glass
            focus: true
            Keys.onEscapePressed: root.page = ""
            onOpenChanged: if (open) forceActiveFocus()

            // manba: bar ostidan osilgan tomchi
            // kalendar va pleyer o'rtadan, qolganlari o'ngdan tushadi
            readonly property bool centered: shown === "cal" || shown === "player"
            sx: centered ? root.clockX : shown === "sys" ? root.sysX : shown === "net" ? root.netX : shown === "notif" ? root.trayX : root.quickX
            sy: root.barH / 2; sr: 19 * Prefs.barZoom
            tx: Math.max(6, Math.min(width - tw - 6, sx - tw / 2)); ty: root.barH + 6
            tw: shown === "cal" ? 340 : 440
            property string last: "quick"
            readonly property string shown: root.page || last
            // ochilayotganda oyna biroz kattalashguncha kutadi, almashganda darhol
            function enterPage() {
                const pages = { sys: sysPage.item, player: playerPage, notif: notifPage, cal: calPage, net: netPage, bt: btPage, quick: quickPage }
                let page = pages[shown]
                // yagona o'ramli sahifada ichidagi bloklar olinadi
                while (page && page.children.length === 1) page = page.children[0]
                stagger.run(page, p < 0.5 ? 180 : 0)
            }
            Stagger { id: stagger }
            Connections { target: root; function onPageChanged() { if (root.page) { panelSplash.last = root.page; panelSplash.forceActiveFocus() } } }
            th: (shown === "sys" ? sysPage.implicitHeight : shown === "player" ? playerPage.implicitHeight : shown === "notif" ? notifPage.implicitHeight : shown === "cal" ? calPage.implicitHeight : shown === "net" ? netPage.implicitHeight : shown === "bt" ? btPage.implicitHeight : quickPage.implicitHeight) + 32

            // og'irroq sahifalar faqat ochiq paytda xotirada turadi
            Loader {
                id: sysPage
                active: panelSplash.alive && panelSplash.shown === "sys"
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
                sourceComponent: ColumnLayout {
                    spacing: 8
                    SysPage { Layout.fillWidth: true; shown: root.page === "sys"; onBack: root.page = "quick" }
                    Mixer { Layout.fillWidth: true; shown: root.page === "sys" }
                }
            }

            PlayerCard {
                id: playerPage
                src: music
                visible: panelSplash.shown === "player"
                shown: visible && root.page === "player"
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
            }

            ColumnLayout {
                id: notifPage
                visible: panelSplash.shown === "notif"
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
                spacing: 8
                RowLayout {
                    Label { text: Tr.t("Bildirishnomalar"); Layout.fillWidth: true; Layout.leftMargin: 6 }
                    Pill { label: "\udb80\udc9b  " + Tr.t("Bezovta qilinmasin"); on: Prefs.dnd; onClicked: Prefs.set("dnd", !Prefs.dnd) }
                    Pill { label: Tr.t("Tozalash"); onClicked: notifs.clear() }
                }
                Label { visible: notifs.history.length === 0; text: Tr.t("Yangi bildirishnoma yo'q"); opacity: 0.6; Layout.margins: 6 }
                ListView {
                    add: Transition { Anim { property: "opacity"; from: 0; to: 1 } }
                    remove: Transition { Anim { property: "opacity"; to: 0; duration: Motion.shortMs } }
                    displaced: Transition { Anim { properties: "x,y" } Anim { property: "opacity"; to: 1 } }
                    Layout.fillWidth: true
                    implicitHeight: Math.min(420, contentHeight)
                    visible: notifs.history.length > 0
                    clip: true
                    spacing: 6
                    model: ScriptModel { values: notifs.history }
                    delegate: NotifCard {
                        required property var modelData
                        n: modelData
                        width: ListView.view.width
                    }
                }
            }

            Calendar {
                id: calPage
                visible: panelSplash.shown === "cal"
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
                today: root.now
            }

            QuickPage {
                id: quickPage
                visible: panelSplash.shown === "quick"
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
                app: root
                idle: idleCtl
                recorder: root.rec
                onOpen: (what) => {
                    root.page = ""
                    if (what === "power") root.power = true
                    else if (what === "settings") settings.open = true
                    else if (what === "wallpapers") wallpapers.open = true
                    else if (what === "emoji") emoji.open = true
                    else if (what === "keys") keys.open = true
                }
            }

            ColumnLayout {
                id: btPage
                visible: panelSplash.shown === "bt"
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
                spacing: 8
                RowLayout {
                    Pill { label: "\udb80\udc4d"; onClicked: root.page = "quick" }
                    Label { text: "Bluetooth"; Layout.fillWidth: true; Layout.leftMargin: 6 }
                    Pill { label: root.btOn ? Tr.t("Yoniq") : Tr.t("O'chiq"); on: root.btOn; onClicked: root.toggleBt() }
                    Pill { label: btScan.running ? Tr.t("Qidirilmoqda") : Tr.t("Qidirish"); onClicked: root.run(btScan) }
                }
                RowLayout {
                    spacing: 6
                    Pill { label: "\udb81\udda9  Wi-Fi"; on: false; Layout.fillWidth: true; Layout.preferredWidth: 1; onClicked: root.page = "net" }
                    Pill { label: "\udb80\udcaf  Bluetooth"; on: true; Layout.fillWidth: true; Layout.preferredWidth: 1; onClicked: root.page = "bt" }
                }
                Label { visible: btCmd.running; text: Tr.t("Bajarilmoqda...") }
                Label { visible: root.actError !== ""; text: root.actError; color: Theme.error; Layout.fillWidth: true; wrapMode: Text.Wrap }
                ListView {
                    add: Transition { Anim { property: "opacity"; from: 0; to: 1 } }
                    remove: Transition { Anim { property: "opacity"; to: 0; duration: Motion.shortMs } }
                    displaced: Transition { Anim { properties: "x,y" } Anim { property: "opacity"; to: 1 } }
                    Layout.fillWidth: true
                    implicitHeight: 320
                    clip: true
                    spacing: 6
                    model: root.btDevices
                    delegate: Pill {
                        required property var modelData
                        required property int index
                        Component.onCompleted: pop(index * 45)
                        width: ListView.view.width
                        label: modelData.name + (modelData.on ? Tr.t("  (ulangan)") : "")
                        on: modelData.on
                        onClicked: root.btTap(modelData)
                    }
                }
            }

            ColumnLayout {
                id: netPage
                visible: panelSplash.shown === "net"
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
                spacing: 8

                RowLayout {
                    Pill { label: "\udb80\udc4d"; onClicked: root.page = "quick" }
                    Label { text: Tr.t("Tarmoqlar"); font.pixelSize: 16; Layout.fillWidth: true; Layout.leftMargin: 6 }
                    Pill { label: root.wifiOn ? Tr.t("Wi-Fi yoniq") : Tr.t("Wi-Fi o'chiq"); onClicked: { root.act(["nmcli", "radio", "wifi", root.wifiOn ? "off" : "on"]); root.wifiOn = !root.wifiOn } }
                    Pill { label: "\uf021"; opacity: listProc.running ? 0.4 : 1; onClicked: root.run(listProc) }
                }

                RowLayout {
                    spacing: 6
                    Pill { label: "\udb81\udda9  Wi-Fi"; on: true; Layout.fillWidth: true; Layout.preferredWidth: 1; onClicked: root.page = "net" }
                    Pill { label: "\udb80\udcaf  Bluetooth"; on: false; Layout.fillWidth: true; Layout.preferredWidth: 1; onClicked: root.page = "bt" }
                }
                // Simli ulanishlar
                Repeater {
                    model: root.devices.filter(d => d.type === "ethernet")
                    delegate: Tile {
                        required property var modelData
                        Layout.preferredWidth: -1
                        icon: "\uf0e8"; title: Tr.t("Simli tarmoq (") + modelData.dev + ")"
                        on: modelData.state === "connected"
                        sub: on ? modelData.con : modelData.state === "unavailable" ? Tr.t("Kabel ulanmagan") : Tr.t("Ulanmagan")
                        onClicked: root.act(["nmcli", "dev", on ? "disconnect" : "connect", modelData.dev])
                    }
                }

                Label { visible: root.netError !== ""; text: root.netError; color: Theme.error; Layout.fillWidth: true; wrapMode: Text.Wrap }
                Label { visible: connectProc.running; text: Tr.t("Ulanmoqda: ") + connectProc.ssid }

                Rectangle {
                    visible: root.askSsid !== ""
                    Layout.fillWidth: true
                    implicitHeight: 72
                    radius: 20
                    color: Theme.container
                    Label { x: 16; y: 10; width: parent.width - 32; text: root.askSsid + Tr.t(" paroli (Enter bosing)") }
                    TextInput {
                        id: pass
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16; bottomMargin: 12 }
                        color: Theme.accent
                        font.pixelSize: 15
                        echoMode: TextInput.Password
                        clip: true
                        onVisibleChanged: {
                            text = ""
                            if (visible) forceActiveFocus()
                            else if (root.page !== "") panelSplash.forceActiveFocus()   // Esc ishlayversin
                        }
                        onAccepted: root.connectWithPassword(text)
                    }
                }

                Label { text: "DNS"; visible: root.active !== null; Layout.leftMargin: 6 }
                GridLayout {
                    visible: root.active !== null
                    columns: 2
                    Repeater {
                        model: [["Avtomatik", ""], ["Cloudflare", "1.1.1.1 1.0.0.1"], ["Google", "8.8.8.8 8.8.4.4"], ["AdGuard", "94.140.14.14 94.140.15.15"]]
                        delegate: Pill {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            label: Tr.t(modelData[0])
                            on: root.dns === modelData[1].split(" ")[0]
                            onClicked: root.setDns(modelData[1])
                        }
                    }
                }
                Label { visible: root.actError !== ""; text: root.actError; color: Theme.error; Layout.fillWidth: true; wrapMode: Text.Wrap }

                ListView {
                    add: Transition { Anim { property: "opacity"; from: 0; to: 1 } }
                    remove: Transition { Anim { property: "opacity"; to: 0; duration: Motion.shortMs } }
                    displaced: Transition { Anim { properties: "x,y" } Anim { property: "opacity"; to: 1 } }
                    Layout.fillWidth: true
                    implicitHeight: 220
                    visible: root.wifiOn
                    clip: true
                    spacing: 6
                    model: root.networks
                    delegate: Rectangle {
                        id: netRow
                        required property var modelData
                        required property int index
                        transform: Jelly { id: netJelly; item: netRow }
                        Component.onCompleted: netJelly.pop(index * 45)
                        width: ListView.view.width
                        height: 48
                        radius: 16
                        color: modelData.used ? Theme.accent : Theme.container
                        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                        readonly property color fg: modelData.used ? Theme.onAccent : Theme.text
                        RowLayout {
                            anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
                            spacing: 10
                            Icon { text: "\uf1eb"; color: fg }
                            Label { text: modelData.ssid; color: fg; Layout.fillWidth: true }
                            Icon { text: "\uf023"; color: fg; visible: modelData.secure; font.pixelSize: 12 }
                            Label { text: modelData.signal + "%"; color: fg; font.pixelSize: 11 }
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.connectTo(parent.modelData) }
                    }
                }
            }
        }
    }

    // ---------- App launcher ----------
    property bool launcher: false
    property string query: ""
    property var usage: ({})     // id -> { count, last }
    readonly property var apps: Search.rank(DesktopEntries.applications.values.filter(a => !a.noDisplay), query, usage, Date.now())
    readonly property string calcResult: Calc.evaluate(query) ?? ""
    FileView {
        id: usageFile
        path: Quickshell.env("HOME") + "/.cache/quickshell-apps"
        printErrors: false
        onLoaded: { try { root.usage = JSON.parse(text()) } catch (e) {} }
    }
    function copyResult() {
        Quickshell.execDetached(["wl-copy", "--", calcResult])
        launcher = false
    }

    onLauncherChanged: if (launcher) { themes = false; Qt.callLater(() => root.splashMenu(menuSplash.area)) }

    function launch(app) {
        if (!app) return
        const next = Object.assign({}, usage)
        next[app.id] = { count: (next[app.id]?.count ?? 0) + 1, last: Date.now() }
        usage = next
        usageFile.setText(JSON.stringify(next))
        if (app.runInTerminal) Quickshell.execDetached(["foot", "-e"].concat(Array.from(app.command)))
        else app.execute()
        launcher = false
    }

    // Chap pastki burchakdagi bo'rtiq tutqich
    PanelWindow {
        visible: Prefs.corners && !root.launcher
        anchors { bottom: true; left: true }
        implicitWidth: 56
        implicitHeight: 56
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-corner"
        mask: Region { item: cornerHit }

        Rectangle {
            property real r: cornerMouse.containsMouse ? 52 : 38
            Behavior on r { Anim {} }
            x: -r
            y: parent.height - r
            width: r * 2
            height: r * 2
            radius: r
            color: Theme.accent
        }
        Icon { x: 7; anchors { bottom: parent.bottom; bottomMargin: 6 }
            text: "\uf00a"; color: Theme.onAccent; font.pixelSize: 16 }
        Item {
            id: cornerHit
            anchors { left: parent.left; bottom: parent.bottom }
            width: 38
            height: 38
            MouseArea {
                id: cornerMouse
                anchors.fill: parent
                hoverEnabled: true
                onEntered: openTimer.restart()
                onExited: openTimer.stop()
                onClicked: { root.page = ""; root.launcher = true }
            }
        }
        Timer { id: openTimer; interval: 150; onTriggered: { root.page = ""; root.launcher = true } }
    }

    PanelWindow {
        visible: menuSplash.alive
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-launcher"
        WlrLayershell.keyboardFocus: root.launcher ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        onVisibleChanged: if (visible) { search.text = ""; appList.currentIndex = 0; search.forceActiveFocus() }

        MouseArea { anchors.fill: parent; onClicked: root.launcher = false }

        Splash {
            id: menuSplash
            anchors.fill: parent
            open: root.launcher
            cardColor: Theme.glass
            srcColor: Theme.accent
            srcStays: true
            srcIcon: "\uf00a"
            srcIconColor: Theme.onAccent

            // manba: chap pastki burchakdagi tutqich
            sx: 0; sy: height; sr: 38
            tx: 34; ty: height - th - 34; tw: 480
            th: Math.min(640, height - 42)

            ColumnLayout {
                anchors { fill: parent; margins: 16 }
                spacing: 12

                ListView {
                    add: Transition { Anim { property: "opacity"; from: 0; to: 1 } }
                    remove: Transition { Anim { property: "opacity"; to: 0; duration: Motion.shortMs } }
                    displaced: Transition { Anim { properties: "x,y" } Anim { property: "opacity"; to: 1 } }
                    id: appList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: root.apps
                    delegate: Rectangle {
                        id: appRow
                        required property var modelData
                        required property int index
                        transform: Jelly { id: appJelly; item: appRow }
                        Connections {
                            target: root
                            function onSplashMenu(area) {
                                const y = appRow.mapToItem(area, 0, 0).y
                                appJelly.pop(140 + Math.max(0, area.height - y) * 0.45)
                            }
                        }
                        width: ListView.view.width
                        height: 56
                        radius: 20
                        color: ListView.isCurrentItem ? Theme.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                        RowLayout {
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                            spacing: 14
                            IconImage {
                                implicitSize: 34
                                source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                            }
                            Label { text: modelData.name; Layout.fillWidth: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: appList.currentIndex = index
                            onClicked: root.launch(modelData)
                        }
                    }
                }

                Rectangle {
                    visible: root.calcResult !== ""
                    Layout.fillWidth: true
                    implicitHeight: 64
                    radius: 22
                    color: Theme.accent
                    Label {
                        anchors { left: parent.left; right: hint.left; margins: 20; verticalCenter: parent.verticalCenter }
                        text: "= " + root.calcResult; color: Theme.onAccent; font.pixelSize: 24; font.weight: Font.DemiBold
                    }
                    Label { id: hint; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                        text: Tr.t("Enter: nusxalash"); color: Theme.onAccent; font.pixelSize: 11 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.copyResult() }
                }

                Rectangle {
                    id: searchBox
                    transform: Jelly { id: searchJelly; item: searchBox }
                    Connections { target: root; function onSplashMenu(area) { searchJelly.pop(130) } }
                    Layout.fillWidth: true
                    implicitHeight: 52
                    radius: 26
                    color: Theme.container
                    Label { x: 20; anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Dastur qidirish..."); opacity: 0.5; visible: search.text === "" }
                    TextInput {
                        id: search
                        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text
                        font.pixelSize: 16
                        clip: true
                        onTextChanged: { root.query = text; appList.currentIndex = 0 }
                        onAccepted: root.calcResult !== "" ? root.copyResult() : root.launch(root.apps[appList.currentIndex])
                        Keys.onDownPressed: appList.incrementCurrentIndex()
                        Keys.onUpPressed: appList.decrementCurrentIndex()
                        Keys.onEscapePressed: root.launcher = false
                    }
                }
            }
        }
    }

    // ---------- Mavzular (o'ng pastki burchak) ----------
    PanelWindow {
        visible: Prefs.corners && !root.themes
        anchors { bottom: true; right: true }
        implicitWidth: 56
        implicitHeight: 56
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-corner-theme"
        mask: Region { item: themeHit }

        Rectangle {
            property real r: themeMouse.containsMouse ? 52 : 38
            Behavior on r { Anim {} }
            x: parent.width - r
            y: parent.height - r
            width: r * 2
            height: r * 2
            radius: r
            color: Theme.accent
        }
        Icon {
            anchors { right: parent.right; rightMargin: 7; bottom: parent.bottom; bottomMargin: 6 }
            text: "\uf1fc"; color: Theme.onAccent; font.pixelSize: 16
        }
        Item {
            id: themeHit
            anchors { right: parent.right; bottom: parent.bottom }
            width: 38
            height: 38
            MouseArea {
                id: themeMouse
                anchors.fill: parent
                hoverEnabled: true
                onEntered: themeTimer.restart()
                onExited: themeTimer.stop()
                onClicked: root.themes = true
            }
        }
        Timer { id: themeTimer; interval: 150; onTriggered: root.themes = true }
    }

    PanelWindow {
        visible: themeSplash.alive
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-themes"
        WlrLayershell.keyboardFocus: root.themes ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.themes = false }

        Splash {
            id: themeSplash
            anchors.fill: parent
            open: root.themes
            cardColor: Theme.glass
            srcColor: Theme.accent
            srcStays: true
            srcRight: true
            srcIcon: "\uf1fc"
            srcIconColor: Theme.onAccent
            focus: true
            Keys.onEscapePressed: root.themes = false
            onOpenChanged: if (open) forceActiveFocus()

            sx: width; sy: height; sr: 38
            tx: width - tw - 34; ty: height - th - 34; tw: 440
            th: themePage.implicitHeight + 32

            ColumnLayout {
                id: themePage
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
                spacing: 8

                Label { text: Tr.t("Mavzular"); Layout.margins: 6 }
                Pill {
                    Layout.fillWidth: true
                    label: "\uf03e  " + Tr.t("Pywal (fon rasmidan)")
                    on: Theme.preset === ""
                    onClicked: Theme.choose("")
                }
                GridLayout {
                    columns: 2
                    columnSpacing: 8
                    rowSpacing: 8
                    Repeater {
                        model: Theme.presets
                        delegate: Rectangle {
                            id: swatch
                            required property var modelData
                            readonly property bool on: Theme.preset === modelData.name
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            implicitHeight: 50
                            radius: on ? 16 : 25
                            color: modelData.surface
                            border.width: on ? 3 : 1
                            border.color: on ? modelData.accent : Qt.alpha(modelData.text, 0.2)
                            Behavior on border.color { ColorAnimation { duration: Motion.shortMs } }
                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
                            scale: sm.pressed ? 0.92 : 1
                            Behavior on scale { Anim {} }
                            transform: Jelly { id: swatchJelly; item: swatch }
                            Connections {
                                target: root
                                function onSplashThemes(area) {
                                    const at = swatch.mapToItem(area, 0, 0)
                                    swatchJelly.pop(130 + Math.max(0, area.height - at.y) * 0.5 + Math.max(0, area.width - at.x) * 0.15)
                                }
                            }
                            Rectangle {
                                x: 14; anchors.verticalCenter: parent.verticalCenter
                                width: 22; height: 22; radius: 11
                                color: swatch.modelData.accent
                            }
                            Label {
                                anchors { left: parent.left; leftMargin: 46; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                                text: swatch.modelData.name
                                color: swatch.modelData.text
                                font.pixelSize: 14
                            }
                            MouseArea {
                                id: sm
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Theme.choose(swatch.modelData.name)
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------- OSD (ovoz / yorqinlik) ----------
    PanelWindow {
        visible: osd.alive
        anchors { top: true; left: true; right: true }
        implicitHeight: 130
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-osd"
        mask: Region {}   // sichqoncha ostidagi oynaga o'tadi

        Splash {
            id: osd
            anchors.fill: parent
            open: root.osdOpen
            cardColor: Theme.glass
            sx: width / 2; sy: -4; sr: 24
            tx: (width - tw) / 2; ty: 34; tw: 320
            th: 64

            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 18 }
                spacing: 12
                M3Slider {
                    Layout.fillWidth: true
                    implicitHeight: 40
                    interactive: false
                    icon: root.osdIcon
                    value: Math.min(1, root.osdValue)
                    Behavior on value { Anim {} }
                }
                Label { text: Math.round(root.osdValue * 100) + "%"; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight }
            }
        }
    }

    // ---------- Power menu ----------
    component PowerFace: Rectangle {
        id: face
        property int index
        readonly property bool selected: root.powerIndex === index
        width: 76
        height: 76
        radius: 38
        color: root.powerAsk === index ? Theme.error : selected ? Theme.accent : "transparent"
        Behavior on color { ColorAnimation { duration: 160 } }
        Icon {
            anchors.centerIn: parent
            text: root.powerItems[face.index].icon
            font.pixelSize: 28
            color: face.selected || root.powerAsk === face.index ? Theme.onAccent : Theme.text
            Behavior on color { ColorAnimation { duration: Motion.shortMs } }
        }
    }

    PanelWindow {
        visible: root.power || closing.running
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-power"
        WlrLayershell.keyboardFocus: root.power ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Timer { id: closing; interval: 700 }
        Connections {
            target: root
            function onPowerChanged() {
                if (!root.power) { closing.restart(); return }
                closing.stop()
                powerKeys.forceActiveFocus()
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: root.power ? 0.5 : 0
            Behavior on opacity { NumberAnimation { duration: 200 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        }
        MouseArea { anchors.fill: parent; onClicked: root.power = false }

        Item {
            id: powerKeys
            focus: true
            Keys.onEscapePressed: root.power = false
            Keys.onLeftPressed: root.powerMove(-1)
            Keys.onRightPressed: root.powerMove(1)
            Keys.onReturnPressed: root.powerTap(root.powerIndex)
            Keys.onEnterPressed: root.powerTap(root.powerIndex)
        }

        Item {
            anchors.centerIn: parent
            width: parent.width
            height: 130
            opacity: root.power ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }

            PillBar {
                id: powerBar
                anchors.fill: parent
                expanded: root.power
                color: Theme.surface
                dropHeight: 92
                gap: 20
                center: offDrop
                leftDrops: [sleepDrop, lockDrop]
                rightDrops: [rebootDrop, exitDrop]

                Drop {
                    id: lockDrop
                    contentWidth: powerBar.dropHeight
                    onTapped: root.powerTap(0)
                    PowerFace { anchors.centerIn: parent; index: 0 }
                }
                Drop {
                    id: sleepDrop
                    contentWidth: powerBar.dropHeight
                    onTapped: root.powerTap(1)
                    PowerFace { anchors.centerIn: parent; index: 1 }
                }
                Drop {
                    id: offDrop
                    contentWidth: powerBar.dropHeight
                    onTapped: root.powerTap(2)
                    PowerFace { anchors.centerIn: parent; index: 2 }
                }
                Drop {
                    id: rebootDrop
                    contentWidth: powerBar.dropHeight
                    onTapped: root.powerTap(3)
                    PowerFace { anchors.centerIn: parent; index: 3 }
                }
                Drop {
                    id: exitDrop
                    contentWidth: powerBar.dropHeight
                    onTapped: root.powerTap(4)
                    PowerFace { anchors.centerIn: parent; index: 4 }
                }
            }
        }

        Label {
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.verticalCenter; topMargin: 80 }
            readonly property var item: root.powerItems[root.powerIndex]
            text: root.powerAsk >= 0 ? Tr.t(item.name) + Tr.t(": tasdiqlash uchun yana bosing") : Tr.t(item.name)
            color: "#ffffff"
            font.pixelSize: 17
            opacity: root.power ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.shortMs } }
        }
    }
}
