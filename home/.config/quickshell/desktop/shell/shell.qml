//@ pragma IconTheme WhiteSur-dark
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    property string panel: ""
    property bool barShown: true
    property bool dockShown: true
    property bool memoShown: false

    function toggle(name: string): void { panel = panel === name ? "" : name; }

    TopBar {
        id: bar
        visible: root.barShown
        openPanel: root.panel
        onToggled: name => root.toggle(name)
        onPressed: root.panel = ""
    }
    Dock { shown: root.dockShown; raised: root.panel === "launchpad"; onPressed: root.panel = ""; onPanelRequested: name => root.toggle(name) }
    Banners {}
    VolumeOverlay { suppressed: root.panel === "control" }

    // Catches clicks outside an open panel. It leaves out the menu bar, so its
    // items still work, and sits below the panel, which is on the layer above.
    PanelWindow {
        visible: root.panel !== "" && root.panel !== "launchpad"
        WlrLayershell.namespace: "shell-dismiss"
        WlrLayershell.layer: WlrLayer.Top
        exclusiveZone: 0
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: root.panel = ""
        }
    }

    AppleMenu { open: root.panel === "apple"; onDismissed: root.panel = "" }
    ControlCenter { open: root.panel === "control"; onDismissed: root.panel = "" }
    ClockPanel { open: root.panel === "clock"; onDismissed: root.panel = "" }
    WeatherPanel { open: root.panel === "weather"; onDismissed: root.panel = "" }
    MediaPanel { open: root.panel === "media"; onDismissed: root.panel = "" }

    Spotlight {
        open: root.panel === "spotlight"
        onDismissed: root.panel = ""
        onPanelRequested: name => root.panel = name
        onShellAction: name => {
            if (name === "memo") root.memoShown = !root.memoShown;
            else if (name === "dock") root.dockShown = !root.dockShown;
            else root.barShown = !root.barShown;
        }
    }
    Clipboard { open: root.panel === "clipboard"; onDismissed: root.panel = "" }
    Memo { open: root.memoShown; onDismissed: root.memoShown = false }
    Launchpad { open: root.panel === "launchpad"; onDismissed: root.panel = "" }

    IpcHandler {
        target: "shell"
        function toggle(panel: string): void { root.toggle(panel); }
        function toggleBar(): void { root.barShown = !root.barShown; }
        function toggleDock(): void { root.dockShown = !root.dockShown; }
        function toggleMemo(): void { root.memoShown = !root.memoShown; }
        function close(): void { root.panel = ""; }
    }
}
