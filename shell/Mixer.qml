import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire

// Ovoz mikseri: har bir dastur, chiqish qurilmasi va mikrofon
ColumnLayout {
    id: mx
    property bool shown: false
    spacing: 8

    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio && !n.isStream)
    readonly property var outputs: nodes.filter(n => n.isSink)
    readonly property var inputs: nodes.filter(n => !n.isSink)

    // karnayga ulangan oqimlar (Music.qml dagi usul)
    PwNodeLinkTracker { id: links; node: Pipewire.defaultAudioSink }
    readonly property var apps: {
        const out = []
        for (let i = 0; i < links.linkGroups.length; i++) {
            const n = links.linkGroups[i].source
            if (n && n.isStream && out.indexOf(n) < 0) out.push(n)
        }
        return out
    }
    PwObjectTracker { objects: mx.shown ? mx.apps.concat(mx.nodes) : [] }

    function title(n) { return n?.properties["application.name"] || n?.description || n?.name || Tr.t("Tovush") }

    component Head: Text {
        color: Theme.text; opacity: 0.6; font.pixelSize: 12
        Layout.leftMargin: 6; Layout.topMargin: 4
    }
    component Device: Rectangle {
        id: dev
        property var node
        property bool on: false
        signal picked()
        Layout.fillWidth: true
        implicitHeight: 40; radius: 20
        color: on ? Theme.accent : Theme.container
        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
        Text {
            anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight; textFormat: Text.PlainText
            text: dev.node?.description || dev.node?.name || ""
            color: dev.on ? Theme.onAccent : Theme.text; font.pixelSize: 13
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dev.picked() }
    }

    Head { text: Tr.t("Ovoz mikseri") }
    Text {
        visible: mx.apps.length === 0
        text: Tr.t("Hozir tovush chiqarayotgan dastur yo'q")
        color: Theme.text; opacity: 0.6; font.pixelSize: 13; Layout.margins: 6
    }
    ListView {
        add: Transition { Anim { property: "opacity"; from: 0; to: 1 } }
        remove: Transition { Anim { property: "opacity"; to: 0; duration: Motion.shortMs } }
        displaced: Transition { Anim { properties: "x,y" } Anim { property: "opacity"; to: 1 } }
        Layout.fillWidth: true
        implicitHeight: Math.min(232, contentHeight)
        visible: mx.apps.length > 0
        clip: true
        spacing: 6
        model: mx.apps
        delegate: Rectangle {
            id: app
            required property var modelData
            readonly property var audio: modelData.audio
            width: ListView.view.width
            height: 54; radius: 22
            color: Theme.container
            Rectangle {
                height: parent.height; radius: 22
                width: Math.max(height, parent.width * Math.min(1, app.audio?.volume ?? 0))
                color: Theme.hover
                opacity: app.audio?.muted ? 0.35 : 1
            }
            Text {
                anchors { left: parent.left; leftMargin: 54; right: percent.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: mx.title(app.modelData); textFormat: Text.PlainText; elide: Text.ElideRight
                color: Theme.text; font.pixelSize: 14
            }
            Text {
                id: percent
                anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
                text: Math.round((app.audio?.volume ?? 0) * 100) + "%"
                color: Theme.text; font.pixelSize: 12
            }
            MouseArea {
                anchors.fill: parent
                preventStealing: true
                function set(x) { if (app.audio) { app.audio.muted = false; app.audio.volume = Math.max(0, Math.min(1, x / width)) } }
                onPressed: (m) => set(m.x)
                onPositionChanged: (m) => set(m.x)
            }
            // belgi: ovozsiz qilish
            Text {
                x: 20; anchors.verticalCenter: parent.verticalCenter
                text: app.audio?.muted ? "\uf026" : "\uf028"
                color: Theme.text; font.family: "Symbols Nerd Font"; font.pixelSize: 17
                MouseArea {
                    anchors { fill: parent; margins: -14 }
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (app.audio) app.audio.muted = !app.audio.muted
                }
            }
        }
    }

    Head { text: Tr.t("Chiqish qurilmasi") }
    Repeater {
        model: mx.outputs
        delegate: Device {
            required property var modelData
            node: modelData
            on: Pipewire.defaultAudioSink === modelData
            onPicked: Pipewire.preferredDefaultAudioSink = modelData
        }
    }
    Head { text: Tr.t("Mikrofonlar"); visible: mx.inputs.length > 0 }
    Repeater {
        model: mx.inputs
        delegate: Device {
            required property var modelData
            node: modelData
            on: Pipewire.defaultAudioSource === modelData
            onPicked: Pipewire.preferredDefaultAudioSource = modelData
        }
    }
}
