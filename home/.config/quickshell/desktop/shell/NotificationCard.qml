// The contents of one notification, for a banner or for the list.
import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: root

    property var item
    property date now
    readonly property bool hovered: hover.hovered
    readonly property var buttons: (item?.actions ?? []).filter(a => a.identifier !== "default" && a.text)
    // Programs also send their own icon this way; that is not a picture.
    readonly property string picture: item?.image.startsWith("image://icon/") ? "" : item?.image ?? ""

    implicitHeight: Math.max(44, words.height) + (buttons.length ? 38 : 0) + 24

    HoverHandler { id: hover }
    MouseArea { anchors.fill: parent; onClicked: Notifications.open(root.item) }

    ClippingRectangle {
        x: 12
        y: 12
        width: 44
        height: 44
        radius: root.picture ? 22 : 0
        color: "transparent"
        Image {
            anchors.fill: parent
            source: root.picture || Notifications.appIcon(root.item)
            sourceSize: Qt.size(128, 128)
            fillMode: root.picture ? Image.PreserveAspectCrop : Image.PreserveAspectFit
            asynchronous: true
            mipmap: true
        }
    }
    // Says which program a contact's picture comes from.
    Image {
        visible: root.picture !== ""
        x: 40
        y: 40
        width: 20
        height: 20
        source: visible ? Notifications.appIcon(root.item) : ""
        sourceSize: Qt.size(64, 64)
        mipmap: true
    }

    Column {
        id: words
        x: 68
        y: 12
        width: root.width - x - 14
        spacing: 2

        Item {
            width: parent.width
            height: 18
            Label { width: parent.width - time.width - 8; height: parent.height; text: root.item?.summary || root.item?.appName || ""; font.weight: Font.Bold }
            Label { id: time; anchors.right: parent.right; height: parent.height; text: Notifications.when(root.item, root.now); font.pixelSize: 11; color: Theme.dim; opacity: root.hovered ? 0 : 1 }
        }
        Label {
            width: parent.width
            visible: text
            // Pictures in the text could make the desktop fetch remote files.
            text: (root.item?.body ?? "").replace(/<img[^>]*>/gi, "").trim().replace(/\n/g, "<br>")
            textFormat: Text.StyledText
            wrapMode: Text.Wrap
            maximumLineCount: 4
            lineHeight: 1.1
        }
    }
    IconButton {
        anchors { right: parent.right; top: parent.top; margins: 8 }
        width: 24
        height: 24
        visible: root.hovered
        symbol: "xmark"
        size: 12
        onClicked: root.item.dismiss()
    }
    Row {
        id: row
        anchors { bottom: parent.bottom; bottomMargin: 12 }
        x: 68
        spacing: 8
        readonly property real share: (root.width - x - 14 - spacing * (root.buttons.length - 1)) / Math.max(1, root.buttons.length)
        Repeater {
            model: root.buttons
            Rectangle {
                required property var modelData
                width: row.share
                height: 28
                radius: 9
                color: press.containsMouse ? Theme.accent : Theme.hover
                Label { anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 12); text: parent.modelData.text; font.pixelSize: 12; font.weight: Font.Medium; color: press.containsMouse ? "#ffffff" : Theme.text }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        const item = root.item;
                        parent.modelData.invoke();
                        if (item && !item.resident && Notifications.list.includes(item))
                            item.dismiss();
                    }
                }
            }
        }
    }
}
