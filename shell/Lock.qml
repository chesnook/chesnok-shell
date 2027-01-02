import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

// Qulflash ekrani (ext-session-lock + PAM)
Scope {
    id: lk
    property string pending: ""       // PAM ga beriladigan parol
    property string message: ""
    property bool suspendAfter: false
    property date now: new Date()
    signal failed()
    property var walls: ({})          // monitor nomi -> fon rasmi

    // awww dan har monitorning joriy rasmini olamiz
    Process {
        id: query
        running: true
        command: ["awww", "query"]
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {}
                for (const line of text.split("\n")) {
                    const m = line.match(/([^\s:]+): \d+x\d+.*image: (.+)$/)
                    if (m) map[m[1]] = "file://" + m[2].split("/").map(encodeURIComponent).join("/")
                }
                lk.walls = map
            }
        }
    }

    function lock() {
        if (locker.locked) return
        query.running = true
        message = ""; pending = ""
        locker.locked = true
    }
    function lockAndSuspend() {
        suspendAfter = true
        if (locker.secure) suspend()
        else lock()
    }
    function suspend() {
        suspendAfter = false
        Quickshell.execDetached(["loginctl", "suspend"])
    }
    function unlock() {
        pending = ""; message = ""; suspendAfter = false
        locker.locked = false
    }
    function submit(text) {
        if (pam.active || !text) return
        pending = text
        message = Tr.t("Tekshirilmoqda...")
        if (!pam.start()) { pending = ""; message = Tr.t("PAM ishga tushmadi") }
    }

    PamContext {
        id: pam
        config: "login"
        onResponseRequiredChanged: {
            if (!responseRequired) return
            respond(lk.pending)
            lk.pending = ""
        }
        onCompleted: (result) => {
            if (result === PamResult.Success) { lk.unlock(); return }
            lk.pending = ""
            lk.message = result === PamResult.MaxTries ? Tr.t("Juda ko'p urinish") : Tr.t("Parol noto'g'ri")
            lk.failed()
        }
    }

    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: locker.locked; onTriggered: lk.now = new Date() }

    IpcHandler {
        target: "lock"
        function lock(): void { lk.lock() }
    }

    WlSessionLock {
        id: locker
        onSecureChanged: if (secure && lk.suspendAfter) lk.suspend()

        WlSessionLockSurface {
            id: surface
            color: Theme.surface

            Item {
                id: screenRoot
                anchors.fill: parent

                // faqat fon rasmi (blur), oynalar ko'rinmaydi
                Image {
                    anchors.fill: parent
                    source: surface.screen ? (lk.walls[surface.screen.name] || "") : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        blurEnabled: true
                        blur: 1.0
                        blurMax: 48
                        autoPaddingEnabled: false
                    }
                }
                // matn o'qilishi uchun xiralashtirish
                Rectangle { anchors.fill: parent; color: Theme.surface; opacity: 0.4 }

                // soat tepasidagi qulf
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.18 - height - 8
                    text: "\uf023"
                    color: Theme.accent
                    font.pixelSize: 40
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.18
                    spacing: 4
                    Text {
                        id: bigClock
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Tr.date(lk.now, Prefs.timeFormat)
                        color: Theme.accent
                        font.pixelSize: 112
                        font.weight: Font.Bold
                        transform: Jelly { id: clockJelly; item: bigClock }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Tr.date(lk.now, "dddd, d MMMM")
                        color: Theme.text
                        font.pixelSize: 20
                    }
                }

                // parol tomchisi yuqoridan uzilib tushadi
                Splash {
                    id: drop
                    anchors.fill: parent
                    cardColor: Theme.container
                    sx: width / 2; sy: -4; sr: 34
                    tw: 360; th: 68
                    tx: (width - tw) / 2; ty: height * 0.56

                    Item {
                        id: field
                        anchors.fill: parent
                        property real shake: 0
                        transform: Translate { x: field.shake }

                        TextInput {
                            id: pass
                            anchors.fill: parent
                            opacity: 0            // o'rniga nuqtalar chiziladi
                            echoMode: TextInput.Password
                            focus: true
                            readOnly: pam.active
                            onAccepted: { lk.submit(text); text = "" }
                            onTextEdited: lk.message = ""
                            Keys.onEscapePressed: text = ""
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: pass.text === ""
                            text: Tr.t("Parolni kiriting")
                            color: Theme.text
                            opacity: 0.5
                            font.pixelSize: 15
                        }
                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            Repeater {
                                model: Math.min(pass.text.length, 18)
                                delegate: Rectangle {
                                    id: dot
                                    required property int index
                                    width: 11; height: 11; radius: 5.5
                                    color: Theme.accent
                                    transform: Jelly { id: dotJelly; item: dot }
                                    Component.onCompleted: if (index === pass.text.length - 1) dotJelly.pop(0)
                                }
                            }
                        }
                        MouseArea { anchors.fill: parent; onClicked: pass.forceActiveFocus() }

                        SequentialAnimation {
                            id: shakeAnim
                            NumberAnimation { target: field; property: "shake"; to: -18; duration: 50 }
                            NumberAnimation { target: field; property: "shake"; to: 14; duration: 70 }
                            NumberAnimation { target: field; property: "shake"; to: -8; duration: 70 }
                            NumberAnimation { target: field; property: "shake"; to: 0; duration: 60 }
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.56 + 88
                    text: lk.message
                    color: lk.message === Tr.t("Tekshirilmoqda...") ? Theme.text : Theme.error
                    Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                    font.pixelSize: 15
                }

                Connections {
                    target: lk
                    function onFailed() {
                        shakeAnim.restart()
                        pass.forceActiveFocus()
                    }
                }
                Component.onCompleted: {
                    drop.open = true
                    clockJelly.pop(250)
                    pass.forceActiveFocus()
                }
            }
        }
    }
}
