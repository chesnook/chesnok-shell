import QtQuick

// Material 3 almashtirgich (bosishni qator o'zi ushlaydi)
Rectangle {
    id: sw
    property bool on: false
    implicitWidth: 52; implicitHeight: 32
    radius: 16
    color: on ? Theme.accent : Theme.containerHighest
    border.width: on ? 0 : 2
    border.color: Theme.outline
    Behavior on color { ColorAnimation { duration: 160 } }
    Rectangle {
        width: sw.on ? 24 : 16; height: width; radius: width / 2
        x: sw.on ? 24 : 8
        anchors.verticalCenter: parent.verticalCenter
        color: sw.on ? Theme.onAccent : Theme.outline
        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
        Behavior on width { NumberAnimation { duration: 160 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
    }
}
