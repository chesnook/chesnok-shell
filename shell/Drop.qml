import QtQuick

// Bitta pill: sirt + M3 holat qatlami (hover, ripple). Joyini PillBar belgilaydi
Item {
    id: drop
    default property alias content: holder.data
    property real contentWidth: 42
    property color surface: "#1b1b21"
    signal tapped()
    signal altTapped()            // o'ng yoki o'rta tugma
    signal scrolled(int step)     // g'ildirak: + yuqoriga, - pastga
    property real wheelSum: 0     // touchpad mayda qadamlar beradi

    property bool shown: false
    property int delay: 0
    property real p: shown ? 1 : 0

    Behavior on p {
        SequentialAnimation {
            PauseAnimation { duration: drop.delay }
            Anim { duration: Motion.spatialMs; easing.bezierCurve: Motion.expressive }
        }
    }
    Behavior on contentWidth { Anim {} }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: drop.surface
        opacity: Prefs.opacity
    }
    Item {
        anchors.fill: parent
        clip: true
        MouseArea {
            anchors.fill: parent
            onWheel: (w) => {
                drop.wheelSum += w.angleDelta.y
                const step = Math.trunc(drop.wheelSum / 120)
                if (!step) return
                drop.wheelSum -= step * 120
                drop.scrolled(step)
            }
        }
        StateLayer {
            radius: drop.height / 2
            buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: (m) => m.button === Qt.LeftButton ? drop.tapped() : drop.altTapped()
        }
        Item { id: holder; anchors.fill: parent }
    }
}
