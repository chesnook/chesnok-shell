import QtQuick
import Quickshell.Widgets

// Material 3 holat qatlami: hover, bosish va ripple. Tugma ichiga qo'yiladi
Item {
    id: st
    property color ink: Theme.text
    property real radius: parent.radius
    property alias pressed: area.pressed
    property alias hovered: area.containsMouse
    property alias buttons: area.acceptedButtons
    signal clicked(var mouse)
    anchors.fill: parent

    Rectangle {
        anchors.fill: parent
        radius: st.radius
        color: st.ink
        visible: opacity > 0
        opacity: area.pressed || area.containsMouse ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: 120 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
    }
    // qirqish qatlami (shader) faqat ripple paytida mavjud: tinch turganda GPU bo'sh
    Loader {
        id: ripple
        property real cx
        property real cy
        anchors.fill: parent
        active: false
        sourceComponent: ClippingRectangle {
            radius: st.radius
            color: "transparent"
            Rectangle {
                id: dot
                property real size: 16
                x: ripple.cx - size / 2; y: ripple.cy - size / 2
                width: size; height: size; radius: size / 2
                color: st.ink
                opacity: 0.14
            }
            ParallelAnimation {
                running: true
                onFinished: Qt.callLater(() => ripple.active = false)
                NumberAnimation { target: dot; property: "size"; to: Math.max(st.width, st.height) * 2.2; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard }
                SequentialAnimation {
                    PauseAnimation { duration: 180 }
                    NumberAnimation { target: dot; property: "opacity"; to: 0; duration: 260 }
                }
            }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: (m) => { ripple.active = false; ripple.cx = m.x; ripple.cy = m.y; ripple.active = true }
        onClicked: (m) => st.clicked(m)
    }
}
