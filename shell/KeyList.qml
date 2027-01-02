import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "keys.js" as Kdl

// Tugmalar ro'yxati: niri config'dan har ochilganda qayta o'qiladi
Scope {
    id: kb
    property bool open: false
    property var all: []
    readonly property var found: {
        const q = search.text.trim().toLowerCase()
        return all.filter(b => (b.key.replace(/ /g, "") + " " + b.key + " " + b.title + " " + b.cmd).toLowerCase().indexOf(q) >= 0)
    }

    Process {
        id: reader
        // include qilingan fayllar o'z joyiga qo'yib o'qiladi
        command: ["bash", "-c", `
            expand() {
                local line inc re='^[[:space:]]*include[[:space:]][^"]*"([^"]+)"'
                [[ -f $1 && $2 -lt 10 ]] || return 0
                while IFS= read -r line || [[ -n $line ]]; do
                    if [[ $line =~ $re ]]; then
                        inc=\${BASH_REMATCH[1]}
                        inc=\${inc/#\\~/$HOME}
                        [[ $inc == /* ]] || inc=$(dirname "$1")/$inc
                        expand "$inc" $(($2 + 1))
                    else printf '%s\\n' "$line"
                    fi
                done < "$1"
            }
            expand "\${NIRI_CONFIG:-\${XDG_CONFIG_HOME:-$HOME/.config}/niri/config.kdl}" 0`]
        stdout: StdioCollector { onStreamFinished: kb.all = Kdl.binds(text) }
    }

    // qs -c chesnok-shell ipc call keys toggle
    IpcHandler {
        target: "keys"
        function toggle(): void { kb.open = !kb.open }
    }

    onOpenChanged: if (open) { reader.running = true; search.text = ""; list.positionViewAtBeginning(); search.forceActiveFocus() }

    PanelWindow {
        visible: splash.alive
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-keys"
        WlrLayershell.keyboardFocus: kb.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: kb.open = false }

        Splash {
            id: splash
            anchors.fill: parent
            open: kb.open
            cardColor: Theme.glass
            srcColor: Theme.accent
            sx: width / 2; sy: height + 20; sr: 34
            tw: Math.min(680, width - 40); th: Math.min(560, height - 100)
            tx: (width - tw) / 2; ty: (height - th) / 2

            // karta ichidagi bosish panelni yopmasin
            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors { fill: parent; margins: 16 }
                spacing: 10

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 52
                    radius: 26
                    color: Theme.container
                    Text { x: 20; anchors.verticalCenter: parent.verticalCenter; text: Tr.t("Tugma yoki amal qidirish..."); color: Theme.text; opacity: 0.5; visible: search.text === "" }
                    TextInput {
                        id: search
                        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text; font.pixelSize: 16; clip: true
                        onTextChanged: list.positionViewAtBeginning()
                        Keys.onUpPressed: list.flick(0, 900)
                        Keys.onDownPressed: list.flick(0, -900)
                        Keys.onEscapePressed: kb.open = false
                    }
                }
                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: kb.found
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        width: list.width; height: 44; radius: 14
                        color: Theme.containerHigh
                        RowLayout {
                            anchors { fill: parent; leftMargin: 8; rightMargin: 14 }
                            spacing: 12
                            Item {
                                Layout.preferredWidth: 230
                                Layout.fillHeight: true
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(parent.width, keyText.implicitWidth + 20); height: 28; radius: 10
                                    color: Theme.accent
                                    Text { id: keyText; anchors { fill: parent; leftMargin: 10; rightMargin: 10 } verticalAlignment: Text.AlignVCenter; text: row.modelData.key; color: Theme.onAccent; font.pixelSize: 13; elide: Text.ElideRight }
                                }
                            }
                            Text { Layout.fillWidth: true; text: Tr.t(row.modelData.title); textFormat: Text.PlainText; color: Theme.text; font.pixelSize: 14; elide: Text.ElideRight }
                        }
                    }
                }
                Text {
                    visible: kb.found.length === 0
                    text: Tr.t("Hech narsa topilmadi")
                    color: Theme.text; opacity: 0.7; font.pixelSize: 13
                }
            }
        }
    }
}
