import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// Material You uslubidagi wallpaper picker
Scope {
    id: wp
    property real originX: 0
    property real barH: 56
    property bool open: false
    property var files: []
    readonly property string dir: Quickshell.env("HOME") + "/Pictures/wallpapers"

    function toggle() { open = !open }
    onOpenChanged: if (open) scan.running = true

    function apply(path) {
        if (!path) return
        Quickshell.execDetached(["awww", "img", "--resize", "crop", "--transition-type", "grow",
            "--transition-pos", "top", "--transition-duration", "1.2", "--transition-fps", "60", path])
        Theme.choose("")          // ranglar rasmdan olinadi
        Theme.wallpaper = path
    }

    Process {
        id: scan
        command: ["sh", "-c", "find -L \"$1\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) | sort", "sh", wp.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                wp.files = text.split("\n").filter(f => f)
                const i = wp.files.indexOf(Theme.wallpaper)
                Qt.callLater(() => { list.currentIndex = Math.max(0, i); list.positionViewAtIndex(list.currentIndex, ListView.Center) })
            }
        }
    }
    IpcHandler {
        target: "wallpaper"
        function toggle(): void { wp.toggle() }
    }

    component Chip: Rectangle {
        id: chip
        property string label
        property bool filled: false
        signal clicked()
        width: t.implicitWidth + 36; height: 44
        radius: am.pressed ? 12 : 22
        color: filled ? Theme.accent : am.containsMouse ? Theme.hover : Theme.container
        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
        scale: am.pressed ? 0.92 : 1
        Behavior on radius { NumberAnimation { duration: 140 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        Behavior on scale { Anim { duration: Motion.shortMs } }
        Text { id: t; anchors.centerIn: parent; text: chip.label; font.family: "Symbols Nerd Font"; font.pixelSize: 14; color: chip.filled ? Theme.onAccent : Theme.text }
        MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
    }

    PanelWindow {
        visible: splash.alive
        anchors { top: true; left: true; right: true; bottom: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region { item: hit }
        Item { id: hit; y: wp.barH; width: parent.width; height: parent.height - y }
        WlrLayershell.namespace: "qs-wallpapers"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: wp.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: wp.open = false }

        Splash {
            id: splash
            anchors.fill: parent
            open: wp.open
            onAliveChanged: if (!alive) wp.files = []
            cardColor: Theme.glass
            focus: true
            sx: wp.originX; sy: wp.barH / 2; sr: 19 * Prefs.barZoom
            tw: Math.min(960, width - 24); tx: Math.max(6, Math.min(width - tw - 6, sx - tw / 2)); ty: wp.barH + 6
            th: body.implicitHeight + 40

            Keys.onEscapePressed: wp.open = false
            Keys.onLeftPressed: list.decrementCurrentIndex()
            Keys.onRightPressed: list.incrementCurrentIndex()
            Keys.onReturnPressed: wp.apply(wp.files[list.currentIndex])
            onOpenChanged: if (open) forceActiveFocus()

            // karta bo'sh joyini bosish yopmasin
            MouseArea { anchors.fill: parent; onWheel: (e) => e.angleDelta.y > 0 ? list.decrementCurrentIndex() : list.incrementCurrentIndex() }

            Column {
                id: body
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 20 }
                spacing: 16

                Text {
                    text: Tr.t("Fon rasmi")
                    color: Theme.text
                    font.pixelSize: 26; font.weight: Font.DemiBold
                }

                // M3 carousel: tanlangan rasm kengayadi
                ListView {
                    add: Transition { Anim { property: "opacity"; from: 0; to: 1 } }
                    remove: Transition { Anim { property: "opacity"; to: 0; duration: Motion.shortMs } }
                    displaced: Transition { Anim { properties: "x,y" } Anim { property: "opacity"; to: 1 } }
                    id: list
                    width: parent.width; height: 270
                    orientation: ListView.Horizontal
                    spacing: 8
                    clip: true
                    cacheBuffer: 800
                    model: wp.files
                    highlightRangeMode: ListView.StrictlyEnforceRange
                    preferredHighlightBegin: (width - 440) / 2
                    preferredHighlightEnd: preferredHighlightBegin + 440
                    highlightMoveDuration: 350
                    delegate: ClippingRectangle {
                        id: item
                        required property string modelData
                        required property int index
                        readonly property bool current: ListView.isCurrentItem
                        readonly property bool active: Theme.wallpaper === modelData
                        width: current ? 440 : 110
                        height: current ? 270 : 230
                        y: (270 - height) / 2
                        radius: current ? 36 : 55
                        color: Theme.container
                        scale: ma.pressed ? 0.95 : 1
                        Behavior on width { Anim {} }
                        Behavior on height { Anim {} }
                        Behavior on radius { Anim {} }
                        Behavior on scale { Anim { duration: Motion.shortMs } }
                        transform: Jelly { id: jelly; item: item }
                        Connections { target: wp; function onOpenChanged() { if (wp.open) jelly.pop(0) } }
                        Component.onCompleted: jelly.pop(0)

                        Image {
                            anchors.centerIn: parent
                            width: 440; height: 270
                            source: "file://" + encodeURI(item.modelData).replace(/#/g, "%23").replace(/\?/g, "%3F")
                            sourceSize.height: 400
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        Rectangle {
                            visible: item.active
                            anchors { right: parent.right; top: parent.top; margins: 14 }
                            width: 34; height: 34; radius: 17
                            color: Theme.accent
                            Text { anchors.centerIn: parent; text: "\uf00c"; color: Theme.onAccent; font.family: "Symbols Nerd Font"; font.pixelSize: 14 }
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: item.current ? wp.apply(item.modelData) : list.currentIndex = item.index
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: wp.files.length === 0
                        text: Tr.t("Rasm topilmadi: ~/Pictures/wallpapers")
                        color: Theme.text
                    }
                }

                Item {
                    width: parent.width; height: 44
                    // rasmdan olingan ranglar
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: -8
                        Repeater {
                            model: [Theme.accent, Theme.hover, Theme.container, Theme.text]
                            delegate: Rectangle {
                                required property color modelData
                                width: 32; height: 32; radius: 16
                                color: modelData
                                border { width: 3; color: Theme.surface }
                                Behavior on color { ColorAnimation { duration: 500 } }
                            }
                        }
                    }
                    Row {
                        anchors.right: parent.right
                        spacing: 8
                        Chip {
                            label: "\uf074  " + Tr.t("Tasodifiy")
                            onClicked: {
                                if (!wp.files.length) return
                                list.currentIndex = Math.floor(Math.random() * wp.files.length)
                                wp.apply(wp.files[list.currentIndex])
                            }
                        }
                        Chip { label: "\uf00c  " + Tr.t("Qo'llash"); filled: true; onClicked: wp.apply(wp.files[list.currentIndex]) }
                    }
                }
            }
        }
    }
}
