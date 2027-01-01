import QtQuick
import Quickshell.Widgets
import Quickshell.Services.Pipewire

// Pixel uslubidagi katta pleyer. src = Music.qml obyekti
ClippingRectangle {
    id: card
    property var src
    property bool shown: false
    readonly property var pl: src?.player ?? null
    readonly property bool only: src?.soundOnly ?? false
    readonly property bool playing: only || (pl?.isPlaying ?? false)
    readonly property bool hasArt: !only && art.status === Image.Ready
    readonly property color fg: hasArt ? "#ffffff" : Theme.text
    property real drag: -1      // surilayotgan joy, -1 = surilmayapti
    readonly property real value: only ? Math.min(1, src?.sound?.audio?.volume ?? 0)
        : drag >= 0 ? drag : (src?.progress ?? 0)

    implicitHeight: 208
    radius: 28
    color: Theme.container

    function time(s) {
        const t = Math.max(0, Math.floor(s))
        return Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0")
    }

    Image {
        id: art
        anchors.fill: parent
        source: card.only ? "" : (card.pl?.trackArtUrl ?? "")
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle {
        anchors.fill: parent
        visible: card.hasArt
        gradient: Gradient {
            GradientStop { position: 0; color: "#80000000" }
            GradientStop { position: 1; color: "#d0000000" }
        }
    }

    component Txt: Text {
        color: card.fg
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
    component Btn: Text {
        id: btn
        property bool can: true
        signal clicked()
        width: 32; height: 32
        color: card.fg
        opacity: can ? 1 : 0.35
        font.family: "Symbols Nerd Font"; font.pixelSize: 18
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (btn.can) btn.clicked() }
    }

    // yuqorida: dastur va chiqish qurilmasi
    Txt { x: 20; y: 16; width: 180; font.pixelSize: 12; opacity: 0.8
        text: card.only ? card.src.appName(card.src.sound) : (card.pl?.identity ?? "") }
    Rectangle {
        anchors { right: parent.right; top: parent.top; margins: 12 }
        width: Math.min(190, device.implicitWidth + 24); height: 28; radius: 14
        color: Theme.accent
        Text {
            id: device
            anchors.centerIn: parent
            width: Math.min(implicitWidth, 166)
            elide: Text.ElideRight
            text: Pipewire.defaultAudioSink?.description ?? Tr.t("Karnay")
            color: Theme.onAccent; font.pixelSize: 11
        }
    }

    // o'rtada: nom, ijrochi va katta tugma
    Column {
        anchors { left: parent.left; leftMargin: 20; right: main.left; rightMargin: 14; verticalCenter: main.verticalCenter }
        spacing: 2
        Txt {
            width: parent.width; font.pixelSize: 19; font.weight: Font.DemiBold
            text: card.only ? (card.src.sound?.properties["media.name"] || Tr.t("Tovush chiqmoqda")) : (card.pl?.trackTitle || Tr.t("Noma'lum"))
        }
        Txt { width: parent.width; font.pixelSize: 13; opacity: 0.8; text: card.only ? "" : (card.pl?.trackArtist ?? "") }
    }
    Rectangle {
        id: main
        anchors { right: parent.right; rightMargin: 20 }
        y: 62
        width: 60; height: 60
        // Pixel'dagidek: ijro paytida yumaloq kvadrat, pauzada doira
        radius: card.playing ? 20 : 30
        Behavior on radius { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        color: Theme.accent
        scale: ma.pressed ? 0.9 : 1
        Behavior on scale { Anim { duration: Motion.shortMs } }
        Text {
            anchors.centerIn: parent
            text: card.only ? (card.src.sound?.audio?.muted ? "\uf026" : "\uf028") : card.playing ? "\uf04c" : "\uf04b"
            color: Theme.onAccent; font.family: "Symbols Nerd Font"; font.pixelSize: 20
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (card.only) { const a = card.src.sound?.audio; if (a) a.muted = !a.muted }
                else if (card.pl?.canTogglePlaying) card.pl.togglePlaying()
            }
        }
    }

    // pastda: oldingi, to'lqinli chiziq, keyingi
    Btn {
        x: 12; y: 144
        visible: !card.only
        text: "\uf048"
        can: card.pl?.canGoPrevious ?? false
        onClicked: card.pl.previous()
    }
    Btn {
        anchors { right: parent.right; rightMargin: 12 }
        y: 144
        visible: !card.only
        text: "\uf051"
        can: card.pl?.canGoNext ?? false
        onClicked: card.pl.next()
    }
    Canvas {
        id: wave
        x: card.only ? 20 : 52; y: 144
        width: card.width - x * 2; height: 32
        property real value: card.value
        property real phase: 0
        property real amp: card.playing && !card.only ? 3.5 : 0
        property color ink: card.fg
        Behavior on amp { NumberAnimation { duration: 300 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        onValueChanged: requestPaint()
        onPhaseChanged: requestPaint()
        onAmpChanged: requestPaint()
        onInkChanged: requestPaint()
        onWidthChanged: requestPaint()
        // 30 kadr yetarli: Canvas protsessorda chiziladi
        Timer {
            interval: 33; repeat: true
            running: card.shown && card.playing && !card.only
            onTriggered: wave.phase += 0.165
        }
        onPaint: {
            const c = getContext("2d")
            c.reset()
            const m = height / 2, end = 4 + (width - 8) * value
            c.lineWidth = 4
            c.lineCap = "round"
            c.strokeStyle = ink
            c.beginPath()
            for (let x = 4; x <= end; x += 2) {
                const y = m + Math.sin(x / 5.5 - phase) * amp
                if (x === 4) c.moveTo(x, y); else c.lineTo(x, y)
            }
            c.stroke()
            c.globalAlpha = 0.35
            c.beginPath(); c.moveTo(end, m); c.lineTo(width - 4, m); c.stroke()
            c.globalAlpha = 1
            c.beginPath(); c.moveTo(end, m - 8); c.lineTo(end, m + 8); c.stroke()
        }
        MouseArea {
            anchors.fill: parent
            preventStealing: true
            enabled: card.only || ((card.pl?.canSeek ?? false) && (card.pl?.length ?? 0) > 0)
            function at(x) { return Math.max(0, Math.min(1, (x - 4) / (width - 8))) }
            function set(x) {
                if (!card.only) card.drag = at(x)
                else if (card.src.sound?.audio) card.src.sound.audio.volume = at(x)
            }
            onPressed: (e) => set(e.x)
            onPositionChanged: (e) => set(e.x)
            onReleased: {
                if (card.drag >= 0 && card.pl) card.pl.position = card.drag * card.pl.length
                card.drag = -1
            }
            onCanceled: card.drag = -1
        }
    }
    Txt {
        x: 56; y: 178; font.pixelSize: 11; opacity: 0.8
        visible: !card.only && (card.pl?.lengthSupported ?? false)
        text: card.time(card.value * (card.pl?.length ?? 0))
    }
    Txt {
        anchors { right: parent.right; rightMargin: 56 }
        y: 178; font.pixelSize: 11; opacity: 0.8
        visible: !card.only && (card.pl?.lengthSupported ?? false)
        text: card.time(card.pl?.length ?? 0)
    }
}
