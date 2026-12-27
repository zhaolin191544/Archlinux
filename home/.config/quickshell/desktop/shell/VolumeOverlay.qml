// Shown for a moment when the volume changes, unless a slider is in view.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool suppressed: false
    property bool settled: false

    visible: hide.running
    WlrLayershell.namespace: "shell-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.bottom: true
    margins.bottom: 110
    color: "transparent"
    mask: Region {}
    implicitWidth: 260
    implicitHeight: 48

    function show(): void { if (settled && !suppressed) hide.restart(); }

    Timer { id: hide; interval: 1400 }
    // The first values arrive while the shell starts.
    Timer { interval: 2000; running: Audio.ready; onTriggered: root.settled = true }
    Connections {
        target: Audio
        function onVolumeChanged() { root.show(); }
        function onMutedChanged() { root.show(); }
    }

    Rectangle {
        anchors.fill: parent
        radius: 24
        color: Theme.glass
        border { width: 1; color: Theme.line }

        Symbol { x: 18; width: 24; anchors.verticalCenter: parent.verticalCenter; text: Audio.symbol; size: 20 }
        Slider {
            anchors { left: parent.left; right: parent.right; leftMargin: 54; rightMargin: 22; verticalCenter: parent.verticalCenter }
            value: Audio.muted ? 0 : Audio.volume
            fill: Theme.text
            knob: false
        }
    }
}
