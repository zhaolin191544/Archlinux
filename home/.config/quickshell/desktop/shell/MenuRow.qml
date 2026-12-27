import QtQuick

Rectangle {
    id: root

    property string text
    property string symbol
    property bool checked: false
    property bool more: false
    signal clicked

    height: 30
    radius: 8
    color: mouse.containsMouse ? Theme.accent : "transparent"

    Symbol {
        id: mark
        x: 8
        width: 18
        anchors.verticalCenter: parent.verticalCenter
        text: root.checked ? "checkmark_alt" : root.symbol
        size: 14
        color: mouse.containsMouse ? "#ffffff" : Theme.text
    }
    Label {
        anchors { left: mark.right; right: parent.right; leftMargin: 6; rightMargin: root.more ? 26 : 10; verticalCenter: parent.verticalCenter }
        text: root.text
        color: mouse.containsMouse ? "#ffffff" : Theme.text
    }
    Symbol {
        visible: root.more && root.symbol !== "chevron_left"
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: "chevron_right"
        size: 12
        color: mouse.containsMouse ? "#ffffff" : Theme.dim
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
