import QtQuick

// Material 3 ikonka tugmasi. Bosilganda shakli doiradan kvadratroqqa o'tadi
Rectangle {
    id: ib
    property string icon
    property bool on: false
    property int size: 40
    signal clicked()
    implicitWidth: size; implicitHeight: size
    radius: layer.pressed ? 12 : size / 2
    color: on ? Theme.accent : Theme.containerHigh
    Behavior on color { ColorAnimation { duration: Motion.shortMs } }
    Behavior on radius { NumberAnimation { duration: 140 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
    Text {
        anchors.centerIn: parent
        text: ib.icon
        color: ib.on ? Theme.onAccent : Theme.text
        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
        font.family: "Symbols Nerd Font"; font.pixelSize: 20
    }
    StateLayer { id: layer; ink: ib.on ? Theme.onAccent : Theme.text; onClicked: ib.clicked() }
}
