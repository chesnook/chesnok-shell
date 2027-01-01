import QtQuick

// Oylik kalendar (hafta dushanbadan boshlanadi)
// Boshqa modullardagi tomchi-zarba tuyg'usi bilan bir xil: tugmalar bosilganda,
// oy almashganda va panel ochilib "bugun" belgisi joyiga tushganda yengil silkinish bor.
Column {
    id: cal
    property date today: new Date()
    property int year: today.getFullYear()
    property int month: today.getMonth()   // 0..11
    signal landed()   // "tomchi joyiga tushdi" — bugungi kun belgisi shunga qarab silkinadi
    readonly property var months: ({
        uz: ["Yanvar", "Fevral", "Mart", "Aprel", "May", "Iyun", "Iyul", "Avgust", "Sentabr", "Oktabr", "Noyabr", "Dekabr"],
        ru: ["Январь", "Февраль", "Март", "Апрель", "Май", "Июнь", "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь"],
        en: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    })[Prefs.lang] ?? []
    readonly property var days: ({
        uz: ["Du", "Se", "Ch", "Pa", "Ju", "Sh", "Ya"],
        ru: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"],
        en: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
    })[Prefs.lang] ?? []
    readonly property int offset: (new Date(year, month, 1).getDay() + 6) % 7
    readonly property real cell: width / 7
    spacing: 6

    // panel ochilib shu ko'rinib qolganda ham "tomchi tushishi" tuyilsin
    onVisibleChanged: if (visible) { gridJelly.pop(40); landed() }

    function reset() {
        if (year === today.getFullYear() && month === today.getMonth()) return
        year = today.getFullYear(); month = today.getMonth()
        gridJelly.pop(0); landed()
    }
    function move(step) {
        const d = new Date(year, month + step, 1)
        year = d.getFullYear(); month = d.getMonth()
        slide.from = step > 0 ? 32 : -32; slide.restart(); fadeIn.restart(); landed()
    }

    component Txt: Text {
        color: Theme.text
        font.pixelSize: 14
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    component Arrow: Rectangle {
        id: arrow
        transform: Jelly { id: arrowJelly; item: arrow }
        property string icon
        signal clicked()
        width: 36; height: 36; radius: 18
        color: am.containsMouse ? Theme.hover : Theme.container
        Behavior on color { ColorAnimation { duration: 160 / Prefs.speed } }
        Txt { anchors.centerIn: parent; text: arrow.icon; font.family: "Symbols Nerd Font" }
        MouseArea {
            id: am
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPressed: arrowJelly.pop(0)
            onClicked: arrow.clicked()
        }
    }
    // bugungi kun doirasi: har oy almashganda / panel ochilganda tomchidek "tushib" silkinadi
    component DayMark: Rectangle {
        id: mark
        transform: Jelly { id: markJelly; item: mark }
        Connections { target: cal; function onLanded() { if (mark.visible) markJelly.pop(110) } }
    }

    Text {
        text: Tr.date(cal.today, Prefs.timeFormat)
        color: Theme.accent
        font.pixelSize: 40
        font.weight: Font.DemiBold
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
    }

    Item {
        width: parent.width
        height: 36
        Arrow { anchors.left: parent.left; icon: "\uf053"; onClicked: cal.move(-1) }
        Item {
            id: monthLabel
            transform: Jelly { id: monthJelly; item: monthLabel }
            anchors.centerIn: parent
            width: monthTxt.implicitWidth
            height: monthTxt.implicitHeight
            Txt {
                id: monthTxt
                anchors.fill: parent
                text: cal.months[cal.month] + " " + cal.year
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
            // bosilsa joriy oyga qaytadi
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: monthJelly.pop(0)
                onClicked: cal.reset()
            }
        }
        Arrow { anchors.right: parent.right; icon: "\uf054"; onClicked: cal.move(1) }
    }

    Row {
        Repeater {
            model: cal.days
            delegate: Txt {
                required property string modelData
                width: cal.cell; height: 24
                text: modelData
                opacity: 0.6
                font.pixelSize: 12
            }
        }
    }

    // kunlar to'ri: oy almashganda bir lahzaga yassilanib (tomchi zarbasi), keyin joyiga tushadi
    Item {
        id: gridWrap
        width: parent.width
        height: grid.implicitHeight
        transform: [ Jelly { id: gridJelly; item: gridWrap }, Translate { id: shift } ]
        Anim { id: slide; target: shift; property: "x"; to: 0; easing.bezierCurve: Motion.decelerate }
        OpacityAnimator { id: fadeIn; target: grid; from: 0; to: 1; duration: Motion.mediumMs }

        Grid {
            id: grid
            width: parent.width
            columns: 7
            Repeater {
                model: 42
                delegate: Item {
                    id: day
                    required property int index
                    readonly property date d: new Date(cal.year, cal.month, index - cal.offset + 1)
                    readonly property bool isToday: d.toDateString() === cal.today.toDateString()
                    width: cal.cell; height: 36
                    DayMark {
                        anchors.centerIn: parent
                        width: 32; height: 32; radius: 16
                        color: Theme.accent
                        visible: day.isToday
                    }
                    Txt {
                        anchors.centerIn: parent
                        text: day.d.getDate()
                        color: day.isToday ? Theme.onAccent : Theme.text
                        Behavior on color { ColorAnimation { duration: Motion.shortMs } }
                        opacity: day.d.getMonth() === cal.month ? 1 : 0.3
                        Behavior on opacity { NumberAnimation { duration: 140 / Prefs.speed; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.standard } }
                    }
                }
            }
        }
    }
}
