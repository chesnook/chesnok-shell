import QtQuick
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// Soat tomchisi ichidagi musiqa pleyer (MPRIS)
Item {
    id: music

    // ---- MPRIS pleyerlar ----
    readonly property var players: Mpris.players.values
    readonly property var playing: players.find(p => p.isPlaying) ?? null
    property var last: null   // pauzadagi pleyer ham biroz ko'rinib tursin
    readonly property var held: players.indexOf(last) >= 0 ? last : null
    readonly property int pauseTimeout: Prefs.musicPause * 1000   // pauzadan keyin soat qaytadigan vaqt (ms)

    onPlayingChanged: {
        if (playing) { last = playing; pauseTimer.stop() }
        else pauseTimer.restart()
    }
    Component.onCompleted: { if (playing) last = playing; if (live) startTimer.restart() }
    Timer { id: pauseTimer; interval: music.pauseTimeout; onTriggered: music.last = null }

    // ---- har qanday tovush: karnayga ulangan faol oqimlar ----
    PwNodeLinkTracker { id: links; node: Pipewire.defaultAudioSink }
    readonly property var groups: {
        const out = []
        for (let i = 0; i < links.linkGroups.length; i++) out.push(links.linkGroups[i])
        return out
    }
    PwObjectTracker { objects: music.groups.concat(music.groups.map(g => g.source)).filter(o => o) }

    function appName(n) { return n?.properties["application.name"] || n?.description || n?.name || Tr.t("Tovush") }
    // pauzadagi pleyerning o'z oqimi (brauzer biroz ochiq qoldiradi) hisoblanmaydi
    function ownStream(n) {
        if (!held) return false
        const a = appName(n).toLowerCase(), b = (held.identity || "").toLowerCase()
        return b !== "" && (a.includes(b) || b.includes(a))
    }
    readonly property var live: groups.find(g => g.state === PwLinkState.Active
        && g.source && g.source.isStream && !ownStream(g.source))?.source ?? null
    property var stream: null
    onLiveChanged: {
        if (live) { stopTimer.stop(); if (stream) stream = live; else startTimer.restart() }
        else { startTimer.stop(); stopTimer.restart() }
    }
    // qisqa signallar (xabar ovozi) pleyerni chiqarmasin
    Timer { id: startTimer; interval: 800; onTriggered: music.stream = music.live }
    Timer { id: stopTimer; interval: 2000; onTriggered: music.stream = null }

    readonly property var sound: playing ? null : stream
    readonly property var player: playing ?? (sound ? null : held)
    readonly property bool soundOnly: sound !== null
    readonly property bool active: player !== null || soundOnly

    readonly property real progress: player && player.lengthSupported && player.length > 0
        ? Math.max(0, Math.min(1, player.position / player.length)) : 0
    // position o'zi yangilanmaydi
    Timer {
        interval: 1000; repeat: true
        running: music.playing !== null && music.visible
        onTriggered: music.playing.positionChanged()
    }

    // o'ng tugma: pauza / davom, MPRIS yo'q bo'lsa ovozni o'chirish
    function toggle() {
        if (soundOnly) { if (sound.audio) sound.audio.muted = !sound.audio.muted }
        else if (player?.canTogglePlaying) player.togglePlaying()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: 34

    component Button: Rectangle {
        id: btn
        property string icon
        property bool main: false
        property bool can: true
        signal clicked()
        anchors.verticalCenter: parent.verticalCenter
        width: main ? 32 : 26
        height: width
        radius: width / 2
        color: main ? Theme.accent : area.containsMouse ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
        opacity: can ? 1 : 0.35
        scale: area.pressed ? 0.85 : 1
        Behavior on scale { Anim { duration: Motion.shortMs } }
        Text {
            anchors.centerIn: parent
            text: btn.icon
            color: btn.main ? Theme.onAccent : Theme.text
            Behavior on color { ColorAnimation { duration: Motion.shortMs } }
            font.family: "Symbols Nerd Font"
            font.pixelSize: 13
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (btn.can) btn.clicked()
        }
    }

    Row {
        id: row
        height: parent.height
        spacing: 4

        // muqova va uning atrofida qo'shiq davomiyligi halqasi
        Item {
            width: 34; height: 34

            Canvas {
                id: ring
                anchors.fill: parent
                property real value: music.progress
                property color fill: Theme.accent
                property color track: Theme.container
                onValueChanged: requestPaint()
                onFillChanged: requestPaint()
                onTrackChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d")
                    c.reset()
                    c.lineWidth = 2.5
                    c.lineCap = "round"
                    c.strokeStyle = track
                    c.beginPath(); c.arc(17, 17, 15.5, 0, Math.PI * 2); c.stroke()
                    if (value <= 0) return
                    c.strokeStyle = fill
                    c.beginPath(); c.arc(17, 17, 15.5, -Math.PI / 2, -Math.PI / 2 + value * Math.PI * 2); c.stroke()
                }
            }
            ClippingRectangle {
                anchors.centerIn: parent
                width: 26; height: 26; radius: 13
                color: Theme.container
                Text {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    text: music.soundOnly ? "\uf028" : "\uf001"
                    color: Theme.accent
                    font.family: "Symbols Nerd Font"
                    font.pixelSize: 12
                }
                Image {
                    id: art
                    anchors.fill: parent
                    source: music.player?.trackArtUrl ?? ""
                    sourceSize: Qt.size(64, 64)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
        }

        // nom ustiga bosilsa Drop'ning tapped() signali ishlaydi
        Text {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 6
            rightPadding: 6
            width: Math.min(implicitWidth, 230)
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: {
                if (music.soundOnly) {
                    const app = music.appName(music.sound)
                    const media = music.sound.properties["media.name"] || ""
                    return media && media !== app && !/^(playback|audio ?stream)$/i.test(media) ? app + " — " + media : app
                }
                const title = music.player?.trackTitle || music.player?.identity || ""
                const artist = music.player?.trackArtist || ""
                return artist ? title + " — " + artist : title
            }
            color: Theme.text
            font.pixelSize: 14
        }

        // MPRIS yo'q tovush uchun faqat ovozini o'chirish mumkin
        Button {
            visible: music.soundOnly
            main: true
            icon: music.sound?.audio?.muted ? "\uf026" : "\uf028"
            onClicked: if (music.sound?.audio) music.sound.audio.muted = !music.sound.audio.muted
        }
        Button {
            visible: !music.soundOnly
            icon: "\uf048"
            can: music.player?.canGoPrevious ?? false
            onClicked: music.player.previous()
        }
        Button {
            visible: !music.soundOnly
            main: true
            icon: music.player?.isPlaying ? "\uf04c" : "\uf04b"
            can: music.player?.canTogglePlaying ?? false
            onClicked: music.player.togglePlaying()
        }
        Button {
            visible: !music.soundOnly
            icon: "\uf051"
            can: music.player?.canGoNext ?? false
            onClicked: music.player.next()
        }
    }
}
