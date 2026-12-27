// A glass panel below the menu bar. The glass is drawn by niri-glass and shows
// at full size at once; only the contents animate, because resizing a glass
// surface every frame cannot keep up with 180 Hz.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool open: false
    property int panelWidth: 360
    property int rightMargin: 10
    property int leftMargin: -1
    property alias tint: plate.color
    default property alias contents: holder.data

    signal dismissed

    visible: open || progress > 0
    property real progress: 0
    Behavior on progress { NumberAnimation { duration: Theme.panel; easing.type: Easing.OutCubic } }
    // Start once the surface is up, or the first frames are lost.
    onBackingWindowVisibleChanged: if (backingWindowVisible) progress = Qt.binding(() => root.open ? 1 : 0)

    WlrLayershell.namespace: "shell-panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusiveZone: 0
    anchors { top: true; right: leftMargin < 0; left: leftMargin >= 0 }
    margins { top: 8; right: rightMargin; left: Math.max(0, leftMargin) }
    color: "transparent"
    implicitWidth: panelWidth
    implicitHeight: Math.max(40, holder.childrenRect.height + 32)

    Rectangle {
        id: plate
        anchors.fill: parent
        radius: 20
        color: Theme.glass
        border { width: 1; color: Theme.line }
    }
    FocusScope {
        anchors.fill: parent
        focus: true
        opacity: root.progress
        scale: 0.96 + 0.04 * root.progress
        transformOrigin: root.leftMargin < 0 ? Item.TopRight : Item.TopLeft
        Keys.onEscapePressed: root.dismissed()

        Item {
            id: holder
            x: 16
            y: 16
            width: parent.width - 32
        }
    }
}
