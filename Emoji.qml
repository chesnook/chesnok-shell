import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Emoji tanlagich: o'zbekcha, ruscha va inglizcha qidiruv
Scope {
    id: em
    property bool open: false
    property bool used: false      // ro'yxat birinchi ochilgandagina yuklanadi
    property var all: []
    property var recent: []

    // apostrof turlari bir xil qilinadi: o‘ oʻ o' -> o'
    function norm(s) { return s.toLowerCase().replace(/[ʻʼ‘’`]/g, "'") }
    readonly property var found: {
        const q = norm(search.text.trim())
        if (!q) {
            const first = recent.map(c => all.find(x => x.e === c)).filter(x => x)
            return first.concat(all.filter(x => recent.indexOf(x.e) < 0))
        }
        const exact = [], rest = []
        for (const x of all) {
            const words = x.uz + " | " + x.ru + " | " + x.en
            if ((" | " + words).indexOf(" | " + q) >= 0) exact.push(x)
            else if (words.indexOf(q) >= 0 || x.e === q) rest.push(x)
        }
        return exact.concat(rest)
    }

    function name(x) { return x ? (x[Prefs.lang] || x.en).split(" | ")[0] : "" }
    function pick(x) {
        if (!x) return
        Quickshell.execDetached(["wl-copy", "--", x.e])
        recent = [x.e].concat(recent.filter(c => c !== x.e)).slice(0, 24)
        recentFile.setText(JSON.stringify(recent))
        open = false
    }

    FileView {
        path: em.used ? Quickshell.shellPath("emoji.json") : ""
        onLoaded: { try { em.all = JSON.parse(text()) } catch (e) {} }
    }
    FileView {
        id: recentFile
        path: Quickshell.env("HOME") + "/.cache/quickshell-emoji"
        printErrors: false
        onLoaded: { try { em.recent = JSON.parse(text()) } catch (e) {} }
    }

    // qs -c chesnok-shell ipc call emoji toggle
    IpcHandler {
        target: "emoji"
        function toggle(): void { em.open = !em.open }
    }

    onOpenChanged: if (open) { used = true; search.text = ""; grid.currentIndex = 0; search.forceActiveFocus() }

    PanelWindow {
        visible: splash.alive
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-emoji"
        WlrLayershell.keyboardFocus: em.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: em.open = false }

        Splash {
            id: splash
            anchors.fill: parent
            open: em.open
            cardColor: Theme.glass
            srcColor: Theme.accent
            sx: width / 2; sy: height + 20; sr: 34
            tw: 480; th: Math.min(480, height - 60)
            tx: (width - tw) / 2; ty: height - th - 34

            ColumnLayout {
                anchors { fill: parent; margins: 16 }
                spacing: 10

                GridView {
                    add: Transition { Anim { property: "opacity"; from: 0; to: 1 } }
                    remove: Transition { Anim { property: "opacity"; to: 0; duration: Motion.shortMs } }
                    displaced: Transition { Anim { properties: "x,y" } Anim { property: "opacity"; to: 1 } }
                    id: grid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: Math.floor(width / 8)
                    cellHeight: 52
                    model: em.found
                    delegate: Rectangle {
                        id: cell
                        required property var modelData
                        required property int index
                        width: grid.cellWidth - 4; height: 48; radius: 16
                        color: GridView.isCurrentItem ? Theme.hover : "transparent"
                        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                        Text { anchors.centerIn: parent; text: cell.modelData.e; font.pixelSize: 28; font.family: "Noto Color Emoji" }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: grid.currentIndex = cell.index
                            onClicked: em.pick(cell.modelData)
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    text: em.found.length ? em.name(em.found[grid.currentIndex]) : Tr.t("Hech narsa topilmadi")
                    color: Theme.text; opacity: 0.7; font.pixelSize: 13; elide: Text.ElideRight
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 52
                    radius: 26
                    color: Theme.container
                    Text { x: 20; anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Emoji qidirish..."); color: Theme.text; opacity: 0.5; visible: search.text === "" }
                    TextInput {
                        id: search
                        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text; font.pixelSize: 16; clip: true
                        onTextChanged: grid.currentIndex = 0
                        onAccepted: em.pick(em.found[grid.currentIndex])
                        Keys.onLeftPressed: grid.moveCurrentIndexLeft()
                        Keys.onRightPressed: grid.moveCurrentIndexRight()
                        Keys.onUpPressed: grid.moveCurrentIndexUp()
                        Keys.onDownPressed: grid.moveCurrentIndexDown()
                        Keys.onEscapePressed: em.open = false
                    }
                }
            }
        }
    }
}
