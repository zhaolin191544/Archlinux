// A macOS-style menu: below the menu bar, or above the Dock when `above` is set.
// `rows` holds { text, run } and optionally symbol, checked, enabled, submenu
// (then the menu stays open), or { separator: true }.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool open: false
    property var rows: []
    property real at: 0 // centre when above, else the left edge
    property int gap: 0
    property bool above: false

    visible: open
    WlrLayershell.namespace: "shell-dismiss"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.open = false
    }
    FontMetrics { id: metrics; font { family: Theme.font; pixelSize: 13 } }
    Rectangle {
        id: plate

        // Wide enough for the longest row, within reason.
        readonly property int wanted: root.rows.reduce((widest, row) => Math.max(widest, metrics.advanceWidth(row.text ?? "") + 74), 200)

        width: Math.min(360, wanted)
        height: Math.min(items.height + 12, root.height - root.gap - 12)
        x: Math.max(8, Math.min(root.width - width - 8, Math.round(root.above ? root.at - width / 2 : root.at)))
        y: root.above ? root.height - root.gap - height : root.gap
        radius: 14
        color: Theme.dark ? "#f22a2a2d" : "#f7f8f8fa"
        border { width: 1; color: Theme.line }
        focus: true
        Keys.onEscapePressed: root.open = false
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Flickable {
            anchors { fill: parent; margins: 6 }
            contentHeight: items.height
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: items
                width: parent.width

                Repeater {
                    model: root.open ? root.rows : []

                    Item {
                        id: row
                        required property var modelData
                        width: items.width
                        height: modelData.separator ? 11 : 30

                        Rectangle { visible: !!row.modelData.separator; x: 10; y: 5; width: parent.width - 20; height: 1; color: Theme.line }
                        MenuRow {
                            anchors.fill: parent
                            visible: !row.modelData.separator
                            enabled: row.modelData.enabled ?? true
                            opacity: enabled ? 1 : 0.4
                            text: row.modelData.text ?? ""
                            symbol: row.modelData.symbol ?? ""
                            checked: !!row.modelData.checked
                            more: !!row.modelData.submenu
                            onClicked: {
                                const chosen = row.modelData;
                                if (!chosen.submenu)
                                    root.open = false;
                                chosen.run();
                            }
                        }
                    }
                }
            }
        }
    }
}
