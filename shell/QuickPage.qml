import QtQuick
import QtQuick.Layouts

// Tezkor sozlamalar (Material 3)
ColumnLayout {
    id: q
    property var app          // shell.qml dagi ShellRoot
    property var idle
    property var recorder
    signal open(string what)  // boshqa oynani ochish
    spacing: 10

    // panel ochilganda bloklar ketma-ket silkinadi
    component Pop: Scale {
        id: pop
        property Item item
        property Jelly j: Jelly { item: pop.item }
        origin.x: j.origin.x; origin.y: j.origin.y
        xScale: j.xScale; yScale: j.yScale
        property Connections c: Connections {
            target: q.app
            function onSplashPanel(area) {
                if (pop.item.visible) pop.j.pop(110 + Math.max(0, pop.item.mapToItem(area, 0, 0).y) * 0.4)
            }
        }
    }

    // M3 Expressive almashtirgich tugma: yoqilsa rang va shakl o'zgaradi
    component Toggle: Rectangle {
        id: tg
        property string icon
        property string title
        property string sub
        property bool on: false
        property bool expandable: false
        signal clicked()
        signal more()
        readonly property color fg: on ? Theme.onAccent : Theme.text
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 68
        radius: layer.pressed ? 14 : on ? 22 : 34
        color: on ? Theme.accent : Theme.containerHigh
        Behavior on radius { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        Behavior on color { ColorAnimation { duration: 180 } }
        transform: Pop { item: tg }
        StateLayer {
            id: layer
            ink: tg.fg
            buttons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => m.button === Qt.RightButton ? tg.more() : tg.clicked()
        }
        RowLayout {
            anchors { fill: parent; leftMargin: 20; rightMargin: 14 }
            spacing: 12
            Text { text: tg.icon; color: tg.fg; font.family: "Symbols Nerd Font"; font.pixelSize: 22 }
            Column {
                Layout.fillWidth: true
                spacing: 1
                Text { width: parent.width; text: tg.title; color: tg.fg; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
                Text { width: parent.width; visible: text !== ""; text: tg.sub; color: tg.fg; opacity: 0.8; font.pixelSize: 11; elide: Text.ElideRight }
            }
            Text {
                visible: tg.expandable
                text: "\udb80\udd42"; color: tg.fg; font.family: "Symbols Nerd Font"; font.pixelSize: 20
                MouseArea { anchors { fill: parent; margins: -12 } cursorShape: Qt.PointingHandCursor; onClicked: tg.more() }
            }
        }
    }

    // tagida yozuvi bor yorliq tugma
    component Shortcut: Column {
        id: sc
        property string icon
        property string title
        signal clicked()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        spacing: 6
        transform: Pop { item: sc }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(84, sc.width); height: 48
            radius: layer.pressed ? 14 : 24
            color: Theme.container
            Behavior on radius { NumberAnimation { duration: 140 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
            Text { anchors.centerIn: parent; text: sc.icon; color: Theme.accent; font.family: "Symbols Nerd Font"; font.pixelSize: 22 }
            StateLayer { id: layer; onClicked: sc.clicked() }
        }
        Text { width: parent.width; text: sc.title; color: Theme.subtext; font.pixelSize: 12; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
    }

    // guruhlangan ro'yxat qatori: chetki burchaklar katta, orasi kichik
    component SwitchRow: Rectangle {
        id: row
        property string icon
        property string title
        property bool on: false
        property bool first: false
        property bool last: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 52
        topLeftRadius: first ? 24 : 6; topRightRadius: first ? 24 : 6
        bottomLeftRadius: last ? 24 : 6; bottomRightRadius: last ? 24 : 6
        color: Theme.container
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: row.clicked() }
        RowLayout {
            anchors { fill: parent; leftMargin: 20; rightMargin: 14 }
            spacing: 14
            Text { text: row.icon; color: Theme.accent; font.family: "Symbols Nerd Font"; font.pixelSize: 20 }
            Text { text: row.title; color: Theme.text; font.pixelSize: 14; Layout.fillWidth: true; elide: Text.ElideRight }
            M3Switch { on: row.on }
        }
    }

    // sarlavha: soat, sana, batareya va ikki tugma
    RowLayout {
        Layout.leftMargin: 8
        spacing: 8
        Column {
            Layout.fillWidth: true
            Text { text: Tr.date(q.app.now, Prefs.timeFormat); color: Theme.text; font.pixelSize: 34; font.weight: Font.Medium
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: q.app.page = "cal" } }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: Tr.date(q.app.now, "dddd, d MMMM") + (q.app.batText ? "  ·  " + q.app.batText + q.app.batTime : "")
                color: Theme.subtext; font.pixelSize: 13
            }
        }
        M3IconButton { size: 44; icon: "\udb81\udc93"; onClicked: q.open("settings") }
        M3IconButton { size: 44; icon: "\udb81\udc25"; on: true; onClicked: q.open("power") }
    }

    M3Slider {
        Layout.fillWidth: true
        icon: "\udb80\udcdf"; value: q.app.brightness
        onMoved: (v) => q.app.setBrightness(v)
    }
    M3Slider {
        Layout.fillWidth: true
        icon: q.app.sink?.audio?.muted ? "\udb81\udd81" : "\udb81\udd7e"
        value: q.app.sink?.audio?.volume ?? 0
        iconToggles: true
        onIconClicked: if (q.app.sink?.audio) q.app.sink.audio.muted = !q.app.sink.audio.muted
        onMoved: (v) => { if (q.app.sink?.audio) { q.app.sink.audio.muted = false; q.app.sink.audio.volume = v } }
    }

    GridLayout {
        columns: 2
        columnSpacing: 8
        rowSpacing: 8
        Toggle {
            icon: q.app.netIcon; title: Tr.t("Internet"); sub: q.app.netName; on: q.app.active !== null; expandable: true
            onClicked: q.app.page = "net"; onMore: q.app.page = "net"
        }
        Toggle {
            icon: "\udb80\udcaf"; title: Tr.t("Bluetooth"); sub: q.app.btOn ? Tr.t("Yoqilgan") : Tr.t("O'chiq"); on: q.app.btOn; expandable: true
            onClicked: q.app.toggleBt(); onMore: q.app.page = "bt"
        }
        Toggle {
            icon: "\udb81\udd94"; title: Tr.t("Tungi rejim"); sub: q.app.nightOn ? Tr.t("Yoqilgan") : Tr.t("O'chiq"); on: q.app.nightOn
            onClicked: q.app.toggleNight()
        }
        Toggle {
            readonly property bool muted: q.app.mic?.audio?.muted ?? false
            icon: muted ? "\udb80\udf6d" : "\udb80\udf6c"; title: Tr.t("Mikrofon"); sub: muted ? Tr.t("O'chiq") : Tr.t("Yoqilgan"); on: !muted
            onClicked: if (q.app.mic?.audio) q.app.mic.audio.muted = !muted
        }
        Toggle {
            icon: "\udb80\udd00"; title: Tr.t("Skrinshot"); sub: Tr.t("O'ng tugma: butun ekran")
            onClicked: q.app.screenshot("screenshot")
            onMore: q.app.screenshot("screenshot-screen")
        }
        Toggle {
            icon: q.recorder.active ? "\udb81\udcdb" : "\udb83\udec2"; title: Tr.t("Ekran yozish")
            sub: q.recorder.active ? q.recorder.time : Tr.t("O'ng tugma: hudud")
            on: q.recorder.active
            onClicked: { if (q.recorder.active) q.recorder.stop(); else { q.app.page = ""; q.recorder.start(false) } }
            onMore: if (!q.recorder.active) { q.app.page = ""; q.recorder.start(true) }
        }
    }

    RowLayout {
        spacing: 8
        Shortcut { icon: "\udb81\ude1a"; title: Tr.t("Tizim"); onClicked: q.app.page = "sys" }
        Shortcut { icon: "\udb83\ude09"; title: Tr.t("Fon rasmi"); onClicked: q.open("wallpapers") }
        Shortcut { icon: "\udb80\uddf2"; title: Tr.t("Emoji"); onClicked: q.open("emoji") }
        Shortcut { icon: "\uf11c"; title: Tr.t("Tugmalar"); onClicked: q.open("keys") }
    }

    ColumnLayout {
        spacing: 2
        SwitchRow { first: true; icon: "\udb84\udd04"; title: "Screensaver"; on: Prefs.saverOn; onClicked: q.idle.toggleSaver() }
        SwitchRow { last: true; icon: "\udb80\udf3e"; title: Tr.t("Avtoqulf"); on: Prefs.lockOn; onClicked: q.idle.toggleLock() }
    }

    // quvvat rejimi: ulangan segment tugmalar
    RowLayout {
        spacing: 2
        Repeater {
            model: [["power-saver", "Saver", "\udb80\udf2a"], ["balanced", "Balanced", "\udb81\uddd1"], ["performance", "Performance", "\udb81\udcc5"]]
            delegate: Rectangle {
                id: seg
                required property var modelData
                required property int index
                readonly property bool on: q.app.profile === modelData[0]
                readonly property color fg: on ? Theme.onAccent : Theme.text
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: 44
                topLeftRadius: on || index === 0 ? 22 : 8; bottomLeftRadius: topLeftRadius
                topRightRadius: on || index === 2 ? 22 : 8; bottomRightRadius: topRightRadius
                color: on ? Theme.accent : Theme.containerHigh
                Behavior on color { ColorAnimation { duration: 160 } }
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    Text { text: seg.modelData[2]; color: seg.fg; font.family: "Symbols Nerd Font"; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: seg.modelData[1]; color: seg.fg; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: q.app.setProfile(seg.modelData[0]) }
            }
        }
    }

    Text { visible: q.app.actError !== ""; text: q.app.actError; color: Theme.error; font.pixelSize: 13; Layout.fillWidth: true; wrapMode: Text.Wrap }
}
