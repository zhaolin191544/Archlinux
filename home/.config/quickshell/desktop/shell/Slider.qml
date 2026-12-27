import QtQuick

Item {
    id: root

    property real value: 0
    property color fill: Theme.accent
    property int thickness: 6
    property bool knob: true
    readonly property bool dragging: mouse.pressed
    property real dragValue: 0
    readonly property real shown: dragging ? dragValue : Math.max(0, Math.min(1, value))
    property bool live: true
    signal moved(real value)

    implicitHeight: 22

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.thickness
        radius: height / 2
        color: Theme.hover

        Rectangle {
            width: Math.max(height, parent.width * root.shown)
            height: parent.height
            radius: parent.radius
            color: root.fill
        }
    }
    Rectangle {
        visible: root.knob
        x: (root.width - width) * root.shown
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        radius: 9
        color: "#ffffff"
        border { width: 1; color: "#26000000" }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        function update(x: real): void {
            root.dragValue = Math.max(0, Math.min(1, x / width));
            if (root.live)
                root.moved(root.dragValue);
        }
        onPressed: event => update(event.x)
        onPositionChanged: event => update(event.x)
        onReleased: if (!root.live) root.moved(root.dragValue)
    }
}
