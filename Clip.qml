import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Clipboard tarixi (cliphist + wl-copy)
Scope {
    id: cl
    property bool open: false
    property var items: []
    property string error: ""
    property bool confirmWipe: false
    signal splashed(Item area)

    readonly property var found: items.filter(i => i.text.toLowerCase().includes(search.text.toLowerCase()))

    function refresh() { if (!list.running) list.running = true }
    function copy(item) {
        if (!item) return
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "sh", item.line])
        open = false
    }
    function remove(item) {
        if (!item || del.running) return
        del.command = ["sh", "-c", "printf '%s' \"$1\" | cliphist delete", "sh", item.line]
        del.running = true
    }
    function wipe() {
        if (!confirmWipe) { confirmWipe = true; return }
        confirmWipe = false
        if (!del.running) { del.command = ["cliphist", "wipe"]; del.running = true }
    }

    Process {
        id: list
        command: ["sh", "-c", "command -v cliphist >/dev/null || exit 127; cliphist list | head -n 100"]
        stdout: StdioCollector {
            onStreamFinished: cl.items = text.split("\n").filter(l => l).map(l => ({ line: l, text: l.slice(l.indexOf("\t") + 1) }))
        }
        onExited: (code) => cl.error = code === 127 ? Tr.t("cliphist o'rnatilmagan") : ""
    }
    Process { id: del; onExited: cl.refresh() }

    IpcHandler {
        target: "clipboard"
        function toggle(): void { cl.open = !cl.open }
    }

    onOpenChanged: {
        confirmWipe = false
        if (!open) return
        search.text = ""
        refresh()
        search.forceActiveFocus()
        Qt.callLater(() => cl.splashed(splash.area))
    }

    PanelWindow {
        visible: splash.alive
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-clipboard"
        WlrLayershell.keyboardFocus: cl.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: cl.open = false }

        // pastki markazdagi tomchidan uzilib chiqadi
        Splash {
            id: splash
            anchors.fill: parent
            open: cl.open
            cardColor: Theme.glass
            srcColor: Theme.accent
            sx: width / 2; sy: height + 20; sr: 34
            tw: 520; th: Math.min(560, height - 60)
            tx: (width - tw) / 2; ty: height - th - 34

            ColumnLayout {
                anchors { fill: parent; margins: 16 }
                spacing: 10

                RowLayout {
                    Text { text: Tr.t("Clipboard"); color: Theme.text; font.pixelSize: 16; Layout.fillWidth: true; Layout.leftMargin: 6 }
                    Rectangle {
                        implicitWidth: wipeText.implicitWidth + 28; implicitHeight: 34; radius: 17
                        color: cl.confirmWipe ? Theme.error : Theme.container
                        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                        Text { id: wipeText; anchors.centerIn: parent; text: cl.confirmWipe ? Tr.t("Yana bosing") : Tr.t("Tozalash"); color: cl.confirmWipe ? Theme.onAccent : Theme.text; font.pixelSize: 13 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cl.wipe() }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Text {
                        anchors.centerIn: parent
                        visible: cl.found.length === 0
                        text: cl.error || Tr.t("Hozircha bo'sh")
                        color: Theme.text; opacity: 0.6; font.pixelSize: 14
                    }
                    ListView {
                        add: Transition { Anim { property: "opacity"; from: 0; to: 1 } }
                        remove: Transition { Anim { property: "opacity"; to: 0; duration: Motion.shortMs } }
                        displaced: Transition { Anim { properties: "x,y" } Anim { property: "opacity"; to: 1 } }
                        id: view
                        anchors.fill: parent
                        clip: true
                        spacing: 4
                        model: cl.found
                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            required property int index
                            width: ListView.view.width
                            height: 50
                            radius: 20
                            color: ListView.isCurrentItem ? Theme.hover : Theme.container
                            Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                            transform: Jelly { id: rowJelly; item: row }
                            Component.onCompleted: rowJelly.pop(Math.min(index, 10) * 30)
                            Connections {
                                target: cl
                                function onSplashed(area) { rowJelly.pop(160 + Math.max(0, 9 - row.index) * 35) }
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPositionChanged: view.currentIndex = row.index
                                onClicked: cl.copy(row.modelData)
                            }
                            Text {
                                anchors { left: parent.left; leftMargin: 18; right: cross.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                text: row.modelData.text
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Theme.text; font.pixelSize: 14
                            }
                            Text {
                                id: cross
                                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                                text: "✕"; color: Theme.text; opacity: 0.6; font.pixelSize: 15
                                MouseArea { anchors { fill: parent; margins: -10 }
                                    cursorShape: Qt.PointingHandCursor; onClicked: cl.remove(row.modelData) }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 52
                    radius: 26
                    color: Theme.container
                    Text { x: 20; anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Qidirish..."); color: Theme.text; opacity: 0.5; visible: search.text === "" }
                    TextInput {
                        id: search
                        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text; font.pixelSize: 16; clip: true
                        onTextChanged: view.currentIndex = 0
                        onAccepted: cl.copy(cl.found[view.currentIndex])
                        Keys.onDownPressed: view.incrementCurrentIndex()
                        Keys.onUpPressed: view.decrementCurrentIndex()
                        Keys.onEscapePressed: cl.open = false
                        Keys.onPressed: (e) => {
                            if (e.key === Qt.Key_Delete && (e.modifiers & Qt.ShiftModifier)) {
                                cl.remove(cl.found[view.currentIndex]); e.accepted = true
                            }
                        }
                    }
                }
            }
        }
    }
}
