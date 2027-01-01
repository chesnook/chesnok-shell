import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

// Bitta bildirishnoma (popup va tarix uchun umumiy)
Rectangle {
    id: card
    property var n
    readonly property bool critical: n?.urgency === NotificationUrgency.Critical
    readonly property string picture: {
        const src = n?.image || n?.appIcon || ""
        if (!src) return ""
        return src.startsWith("/") || src.includes(":") ? src : Quickshell.iconPath(src, true)
    }
    implicitHeight: body.implicitHeight + 24
    radius: 24
    color: Theme.container
    border.width: critical ? 2 : 0
    border.color: Theme.error

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const def = card.n?.actions.find(a => a.identifier === "default")
            if (def) def.invoke()
            else card.n?.dismiss()
        }
    }

    ClippingRectangle {
        id: pic
        x: 14; y: 14
        width: card.picture ? 40 : 0; height: 40; radius: 14
        color: "transparent"
        Image { anchors.fill: parent; source: card.picture; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(80, 80) }
    }

    Column {
        id: body
        x: card.picture ? 66 : 16
        y: 12
        width: card.width - x - 14
        spacing: 3

        Item {
            width: parent.width; height: 18
            Text { width: parent.width - 28; text: card.n?.appName ?? ""; color: Theme.text; opacity: 0.6; font.pixelSize: 11; elide: Text.ElideRight; textFormat: Text.PlainText }
            Text {
                anchors.right: parent.right
                text: "\uf00d"; color: Theme.text; font.family: "Symbols Nerd Font"; font.pixelSize: 14
                MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: card.n?.dismiss() }
            }
        }
        Text { width: parent.width; text: card.n?.summary ?? ""; color: Theme.text; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
        Text {
            width: parent.width; visible: text !== ""
            text: card.n?.body ?? ""; color: Theme.text; font.pixelSize: 13
            wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.PlainText
        }
        Flow {
            width: parent.width; spacing: 6
            Repeater {
                model: (card.n?.actions ?? []).filter(a => a.identifier !== "default")
                delegate: Rectangle {
                    id: act
                    required property var modelData
                    width: label.implicitWidth + 24; height: 30; radius: 15
                    color: Theme.hover
                    Text { id: label; anchors.centerIn: parent; text: act.modelData.text; color: Theme.text; font.pixelSize: 12 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: act.modelData.invoke() }
                }
            }
        }
    }
}
