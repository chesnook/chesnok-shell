import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Sozlamalar oynasi
Scope {
    id: sp
    property real originX: 0
    property real barH: 56
    property bool open: false
    property int tab: 0
    signal themesRequested()
    signal historyCleared()

    IpcHandler {
        target: "settings"
        function toggle(): void { sp.open = !sp.open }
    }

    component Btn: Rectangle {
        id: btn
        property string label
        property bool on: false
        signal clicked()
        implicitWidth: t.implicitWidth + 28
        implicitHeight: 40
        radius: area.pressed ? 12 : 20
        color: on ? Theme.accent : area.containsMouse ? Theme.hover : Theme.containerHigh
        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
        Behavior on radius { NumberAnimation { duration: 140 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        Text { id: t; anchors.centerIn: parent; text: btn.label; color: btn.on ? Theme.onAccent : Theme.text; font.pixelSize: 13 }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
    }
    component Head: Text {
        color: Theme.text; opacity: 0.7; font.pixelSize: 12
        Layout.topMargin: 6; Layout.leftMargin: 6
    }
    // yoqish tugmasi + vaqt tanlash
    component Choice: RowLayout {
        id: ch
        property string key
        property var values: []
        property var labels: []
        spacing: 6
        Repeater {
            model: ch.values
            delegate: Btn {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                label: ch.labels[index]
                on: Prefs[ch.key] === modelData
                onClicked: Prefs.set(ch.key, modelData)
            }
        }
    }
    component Switch: Rectangle {
        id: sw
        property string key
        property string title
        Layout.fillWidth: true
        implicitHeight: 52
        radius: 16
        color: Theme.container
        Text {
            anchors { left: parent.left; leftMargin: 18; right: knob.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: sw.title; color: Theme.text; font.pixelSize: 14; elide: Text.ElideRight
        }
        M3Switch { id: knob; on: Prefs[sw.key]; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Prefs.set(sw.key, !Prefs[sw.key]) }
    }
    // surgich; live: false bo'lsa qiymat qo'yib yuborilganda qo'llanadi
    component Slide: ColumnLayout {
        id: sl
        property string key
        property string title
        property real from: 0
        property real to: 1
        property real step: 0.05
        property bool percent: true
        property bool live: true
        property real held: -1
        readonly property real value: held >= 0 ? held : Prefs[key]
        spacing: 2
        RowLayout {
            Head { text: sl.title; Layout.fillWidth: true }
            Head { text: sl.percent ? Math.round(sl.value * 100) + "%" : Math.round(sl.value) + " px"; Layout.rightMargin: 6 }
        }
        Rectangle {
            id: track
            Layout.fillWidth: true
            implicitHeight: 26
            radius: 13
            color: Theme.container
            Rectangle {
                height: parent.height; radius: 13
                width: height + (parent.width - height) * (sl.value - sl.from) / (sl.to - sl.from)
                color: Theme.accent
            }
            MouseArea {
                anchors.fill: parent
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                function at(x) {
                    const r = Math.max(0, Math.min(1, (x - 13) / (width - 26)))
                    const v = sl.from + Math.round(r * (sl.to - sl.from) / sl.step) * sl.step
                    return Number(v.toFixed(2))
                }
                function move(x) { if (sl.live) Prefs.set(sl.key, at(x)); else sl.held = at(x) }
                onPressed: (e) => move(e.x)
                onPositionChanged: (e) => move(e.x)
                onReleased: { if (sl.held >= 0) Prefs.set(sl.key, sl.held); sl.held = -1 }
                onCanceled: sl.held = -1
            }
        }
    }

    PanelWindow {
        visible: splash.alive
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region { item: hit }
        Item { id: hit; y: sp.barH; width: parent.width; height: parent.height - y }
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qs-settings"
        WlrLayershell.keyboardFocus: sp.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: sp.open = false }

        Splash {
            id: splash
            anchors.fill: parent
            open: sp.open
            cardColor: Theme.glass
            focus: true
            Keys.onEscapePressed: sp.open = false
            onOpenChanged: if (open) forceActiveFocus()
            sx: sp.originX; sy: sp.barH / 2; sr: 19 * Prefs.barZoom
            tw: 460; th: Math.min(body.implicitHeight + 32, height - 50)
            tx: Math.max(6, Math.min(width - tw - 6, sx - tw / 2)); ty: sp.barH + 6

            Flickable {
                anchors { fill: parent; margins: 16 }
                contentHeight: body.implicitHeight
                clip: true

                ColumnLayout {
                    id: body
                    width: parent.width
                    spacing: 6

                    Text { text: Tr.t("Sozlamalar"); color: Theme.text; font.pixelSize: 20; font.weight: Font.DemiBold; Layout.leftMargin: 6 }

                    RowLayout {
                        spacing: 6
                        Repeater {
                            model: ["Ko'rinish", "Animatsiya", "Umumiy"]
                            delegate: Btn {
                                required property string modelData
                                required property int index
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                label: Tr.t(modelData)
                                on: sp.tab === index
                                onClicked: sp.tab = index
                            }
                        }
                    }

                    // ---- ko'rinish ----
                    ColumnLayout {
                        visible: sp.tab === 0
                        onVisibleChanged: if (visible) fade0.restart()
                        OpacityAnimator on opacity { id: fade0; from: 0; to: 1; duration: Motion.mediumMs }
                        spacing: 6
                        Slide { key: "opacity"; title: Tr.t("Shaffoflik (qancha quyuq)"); from: 0.4; to: 1 }
                        Slide { key: "zoom"; title: Tr.t("Oynalar kattaligi"); from: 0.8; to: 1.4; live: false }
                        Slide { key: "barZoom"; title: Tr.t("Yuqori panel kattaligi"); from: 0.8; to: 1.4; live: false }
                        Slide { key: "radius"; title: Tr.t("Burchak yumaloqligi"); from: 4; to: 44; step: 2; percent: false }
                        Switch { key: "barOpen"; title: Tr.t("Panel doim yoyiq") }
                        Switch { key: "corners"; title: Tr.t("Burchak tugmalari") }
                        Btn { Layout.fillWidth: true; label: Tr.t("Mavzular"); onClicked: { sp.open = false; sp.themesRequested() } }
                    }

                    // ---- animatsiya ----
                    ColumnLayout {
                        visible: sp.tab === 1
                        onVisibleChanged: if (visible) fade1.restart()
                        OpacityAnimator on opacity { id: fade1; from: 0; to: 1; duration: Motion.mediumMs }
                        spacing: 6
                        Slide { key: "speed"; title: Tr.t("Animatsiya tezligi"); from: 0.5; to: 2; step: 0.1 }
                        Slide { key: "bounce"; title: Tr.t("Harakat ko'lami"); from: 0; to: 1.8; step: 0.1 }
                        Btn { Layout.fillWidth: true; label: Tr.t("Sinab ko'rish"); onClicked: { splash.replay() } }
                    }

                    // ---- umumiy ----
                    ColumnLayout {
                        visible: sp.tab === 2
                        onVisibleChanged: if (visible) fade2.restart()
                        OpacityAnimator on opacity { id: fade2; from: 0; to: 1; duration: Motion.mediumMs }
                        spacing: 6
                        Head { text: Tr.t("Til") }
                        Choice { key: "lang"; values: ["uz", "ru", "en"]; labels: ["O'zbekcha", "Русский", "English"] }
                        Head { text: Tr.t("Soat") }
                        Choice { key: "clock12"; values: [false, true]; labels: [Tr.t("24 soat"), Tr.t("12 soat")] }
                        Head { text: Tr.t("Screensaver boshlanishi") }
                        Choice { key: "saverSec"; values: [60, 150, 300, 420]; labels: ["1", "2.5", "5", "7"].map(n => n + " " + Tr.t("daq")) }
                        Head { text: Tr.t("Avtoqulf vaqti") }
                        Choice { key: "lockSec"; values: [300, 600, 900, 1800]; labels: ["5", "10", "15", "30"].map(n => n + " " + Tr.t("daq")) }
                        Head { text: Tr.t("Pauzadagi pleyer ko'rinib turishi") }
                        Choice { key: "musicPause"; values: [10, 30, 60, 300]; labels: ["10 " + Tr.t("son"), "30 " + Tr.t("son"), "1 " + Tr.t("daq"), "5 " + Tr.t("daq")] }
                        Btn { Layout.fillWidth: true; label: Tr.t("Launcher tarixini tozalash"); onClicked: sp.historyCleared() }
                    }

                    Btn { Layout.fillWidth: true; Layout.topMargin: 8; label: Tr.t("Ko'rinishni asliga qaytarish"); onClicked: Prefs.resetLook() }
                }
            }
        }
    }
}
