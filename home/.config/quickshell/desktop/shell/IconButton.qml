import QtQuick

Rectangle {
    id: root

    property string symbol
    property int size: 16
    signal clicked

    implicitWidth: 32
    implicitHeight: 32
    radius: height / 2
    color: mouse.containsMouse ? Theme.hover : "transparent"
    scale: mouse.pressed ? 0.92 : 1
    Behavior on color { ColorAnimation { duration: Theme.quick } }
    Behavior on scale { NumberAnimation { duration: Theme.quick } }

    Symbol {
        anchors.centerIn: parent
        text: root.symbol
        size: root.size
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
