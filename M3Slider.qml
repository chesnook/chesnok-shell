import QtQuick

// Material 3 slayder: qalin yo'lak, ingichka tutqich, ikki tomonda bo'shliq
Item {
    id: sl
    property real value: 0
    property string icon
    property bool iconToggles: false
    property bool interactive: true
    signal moved(real v)
    signal iconClicked()

    implicitHeight: 48
    readonly property real track: Math.min(40, height)
    readonly property real gap: 6
    property real handleW: area.pressed ? 2 : 4
    Behavior on handleW { Anim { duration: Motion.shortMs } }
    readonly property real pos: (width - handleW) * Math.max(0, Math.min(1, shownValue))
    // tashqaridan o'zgarsa silliq suriladi, barmoq ostida kechikmaydi
    property real shownValue: value
    Behavior on shownValue { enabled: !area.pressed; Anim { duration: Motion.shortMs } }
    // belgi to'ldirilgan qismga sig'masa, bo'sh qismga o'tadi
    readonly property bool iconInside: pos - gap >= 40

    // to'ldirilgan qism: tashqi burchak katta, ichki burchak kichik
    Item {
        width: Math.max(0, sl.pos - sl.gap); height: sl.track
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        Rectangle { width: parent.width + 14; height: parent.height; radius: 14; color: Theme.accent; visible: parent.width > 14 }
        // ichki (o'ng) burchak
        Rectangle { x: parent.width - width; width: Math.min(14, parent.width); height: parent.height; radius: 4; color: Theme.accent }
    }
    Item {
        x: sl.pos + sl.handleW + sl.gap
        width: Math.max(0, sl.width - x); height: sl.track
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        Rectangle { x: -14; width: parent.width + 14; height: parent.height; radius: 14; color: Theme.containerHighest; visible: parent.width > 14 }
        Rectangle { width: Math.min(14, parent.width); height: parent.height; radius: 4; color: Theme.containerHighest }
        Rectangle { x: parent.width - 12; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 4; radius: 2; color: Theme.accent; visible: parent.width > 20 }
    }
    Rectangle {
        x: sl.pos; width: sl.handleW; height: parent.height; radius: width / 2
        color: Theme.accent
        visible: sl.interactive
    }
    Text {
        id: glyph
        x: sl.iconInside ? 13 : sl.pos + sl.handleW + sl.gap + 12
        anchors.verticalCenter: parent.verticalCenter
        text: sl.icon
        color: sl.iconInside ? Theme.onAccent : Theme.text
        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
        font.family: "Symbols Nerd Font"; font.pixelSize: 20
    }
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: sl.interactive
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        function set(x) { sl.moved(Math.max(0, Math.min(1, x / width))) }
        onPressed: (m) => set(m.x)
        onPositionChanged: (m) => set(m.x)
    }
    // slayder ustida turadi: belgiga bosish qiymatni o'zgartirmasin
    MouseArea {
        visible: sl.iconToggles
        x: glyph.x - 13; width: 46; height: parent.height
        cursorShape: Qt.PointingHandCursor
        onClicked: sl.iconClicked()
    }
}
