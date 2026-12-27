pragma Singleton
// Colours, sizes and fonts shared by every surface. The mode and accent come
// from the state file that tools/desktop-theme writes.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    readonly property bool dark: state.mode !== "light"
    readonly property string wallpaper: state.wallpaper
    readonly property color accent: dark ? "#0a84ff" : "#007aff"
    readonly property color text: dark ? "#f5f5f7" : "#1d1d1f"
    readonly property color dim: dark ? "#a8a8ad" : "#5f5f65"
    readonly property color glass: dark ? "#8c1c1c1e" : "#c0f5f5f7"
    readonly property color bar: dark ? "#8c101012" : "#a6f5f5f7"
    readonly property color card: dark ? "#1affffff" : "#80ffffff"
    readonly property color hover: dark ? "#2effffff" : "#1f000000"
    readonly property color line: dark ? "#1fffffff" : "#1a000000"
    readonly property color red: dark ? "#ff453a" : "#ff3b30"

    readonly property string font: "Maple Mono NF CN"
    readonly property string symbols: "Framework7 Icons"
    readonly property int quick: 120
    readonly property int panel: 240

    FileView {
        path: `${Quickshell.env("HOME")}/.local/state/desktop-theme/state.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        JsonAdapter {
            id: state
            property string mode: "dark"
            property string wallpaper: ""
        }
    }
}
