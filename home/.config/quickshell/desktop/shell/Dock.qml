// The glass plate and the icons are separate surfaces: niri-glass shapes the
// glass to the whole surface, and magnified icons rise above the plate.
import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    property bool shown: true
    // Launchpad covers everything but the Dock, which then moves above it.
    property bool raised: false
    readonly property int layer: raised ? WlrLayer.Overlay : WlrLayer.Top
    signal pressed
    signal panelRequested(string panel)

    readonly property string home: Quickshell.env("HOME")
    readonly property var pinned: Apps.pinned
    readonly property var screenshot: ({ name: "截图", icon: "screenshot", command: [home + "/.local/bin/shot", "region"], secondary: [home + "/.local/bin/shot", "full"] })

    // Running programs that are not pinned, one entry each.
    readonly property var others: {
        const seen = new Set();
        const list = [];
        for (const w of Niri.windows.slice().sort((a, b) => a.id - b.id)) {
            const id = w.app_id ?? "";
            if (!id || seen.has(id) || pinned.some(p => p.match?.test(id)))
                continue;
            seen.add(id);
            list.push(id);
        }
        return list;
    }
    // Compared as text so that focus changes do not rebuild the row.
    property string otherIds: others.join("\n")
    readonly property var entries: {
        // Read so that the row is rebuilt once the program list has loaded.
        const loaded = DesktopEntries.applications.values.length;
        const extra = otherIds.split("\n").filter(id => id).map(id => {
            const entry = DesktopEntries.heuristicLookup(id);
            return { name: entry?.name ?? id, theme: entry?.icon ?? id, appId: id, command: entry ? Array.from(entry.command) : [] };
        });
        return pinned.concat({ separator: true }, extra, screenshot);
    }

    readonly property int baseSize: 54
    readonly property int maxSize: 80
    readonly property int separatorSize: 14
    readonly property int reach: 130
    readonly property int sidePadding: 8
    readonly property int verticalPadding: 7
    readonly property int screenMargin: 6
    readonly property int labelSpace: 44

    readonly property int restWidth: entries.reduce((sum, e) => sum + restSize(e), 0)
    readonly property int maxGrowth: 64
    readonly property int plateWidth: 2 * Math.ceil((restWidth + maxGrowth) / 2) + 2 * sidePadding

    function restSize(entry: var): int { return entry.separator ? separatorSize : baseSize; }
    function windowsOf(entry: var): var {
        return Niri.windows.filter(w => entry.appId ? w.app_id === entry.appId : entry.match?.test(w.app_id ?? ""))
            .sort((a, b) => (b.focus_timestamp?.secs ?? 0) - (a.focus_timestamp?.secs ?? 0));
    }

    property real pointerX: 0
    // Distances use the resting centres, so growing icons cannot feed back into
    // their own size.
    readonly property var row: {
        let rest = -restWidth / 2;
        const sizes = entries.map(entry => {
            const size = restSize(entry), centre = rest + size / 2;
            rest += size;
            const d = Math.abs(pointerX - centre);
            if (entry.separator || d >= reach)
                return size;
            const wave = Math.cos(Math.PI * d / (2 * reach));
            return size + (maxSize - baseSize) * wave * wave * engaged.value;
        });
        let x = -sizes.reduce((sum, size) => sum + size, 0) / 2;
        return { sizes, lefts: sizes.map(size => { const left = x; x += size; return left; }) };
    }

    Spring {
        id: engaged
        target: hover.hovered && !menu.open ? 1 : 0
    }

    PanelWindow {
        id: plate
        visible: root.shown
        WlrLayershell.namespace: "shell-dock"
        WlrLayershell.layer: root.layer
        exclusiveZone: implicitHeight
        anchors.bottom: true
        margins.bottom: root.screenMargin
        color: "transparent"
        mask: Region {}
        implicitWidth: root.plateWidth
        implicitHeight: root.baseSize + 2 * root.verticalPadding

        Rectangle {
            anchors.fill: parent
            radius: 24
            color: Theme.dark ? "#59202024" : "#73f5f5f7"
            border { width: 1; color: Theme.line }
        }
    }

    PanelWindow {
        id: iconLayer
        // Of two surfaces on one layer the later one is on top, so the icons
        // wait until the plate is there.
        visible: root.shown && plate.backingWindowVisible

        WlrLayershell.namespace: "shell-dock-icons"
        WlrLayershell.layer: root.layer
        exclusionMode: ExclusionMode.Ignore
        anchors.bottom: true
        margins.bottom: root.screenMargin
        color: "transparent"
        implicitWidth: root.plateWidth
        implicitHeight: root.maxSize + 2 * root.verticalPadding + root.labelSpace

        // One region per icon: the empty space beside a magnified icon must
        // still let clicks through to the window below.
        mask: Region {
            regions: Array.from({ length: slots.count }, (_, i) => slots.itemAt(i)?.region).filter(r => r)
        }

        Item {
            anchors.fill: parent

            HoverHandler {
                id: hover
                onPointChanged: if (hovered) root.pointerX = point.position.x - iconLayer.width / 2
            }

            Repeater {
                id: slots
                model: root.entries

                Item {
                    id: slot

                    required property var modelData
                    required property int index
                    readonly property Region region: Region { item: slot }
                    readonly property var windows: modelData.separator ? [] : root.windowsOf(modelData)
                    property real lift: 0

                    x: iconLayer.width / 2 + root.row.lefts[index]
                    y: iconLayer.height - root.verticalPadding - height
                    width: root.row.sizes[index]
                    height: modelData.separator ? root.baseSize : width

                    onWindowsChanged: if (windows.length) bounce.loops = 1

                    Rectangle {
                        visible: slot.modelData.separator ?? false
                        anchors.centerIn: parent
                        width: 1
                        height: parent.height - 14
                        color: Theme.dark ? "#4dffffff" : "#33000000"
                    }
                    Image {
                        visible: !slot.modelData.separator
                        // The tiles in icons/dock have this margin built in.
                        readonly property real inset: slot.modelData.icon ? 0 : parent.width * 0.07
                        x: inset
                        width: parent.width - 2 * inset
                        height: parent.height - 2 * inset
                        y: inset - slot.lift
                        source: slot.modelData.icon ? Qt.resolvedUrl(`icons/dock/${slot.modelData.icon}.png`)
                            : slot.modelData.theme?.startsWith("/") ? `file://${slot.modelData.theme}`
                            : slot.modelData.theme ? Quickshell.iconPath(slot.modelData.theme, "application-x-executable") : ""
                        sourceSize: slot.modelData.icon ? undefined : Qt.size(256, 256)
                        mipmap: true
                        opacity: mouse.pressed ? 0.75 : 1
                    }
                    Rectangle {
                        visible: slot.windows.length > 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: -4
                        width: 4
                        height: 4
                        radius: 2
                        color: Theme.text
                    }
                    Rectangle {
                        visible: mouse.containsMouse && !menu.open && !slot.modelData.separator
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.top
                        anchors.bottomMargin: 8
                        width: name.implicitWidth + 20
                        height: 26
                        radius: 8
                        color: Theme.dark ? "#e62c2c2e" : "#f2ffffff"
                        border { width: 1; color: Theme.line }

                        Label {
                            id: name
                            anchors.centerIn: parent
                            text: slot.modelData.name ?? ""
                            font.pixelSize: 12
                        }
                    }

                    SequentialAnimation {
                        id: bounce
                        loops: 4
                        NumberAnimation { target: slot; property: "lift"; to: 22; duration: 260; easing.type: Easing.OutQuad }
                        NumberAnimation { target: slot; property: "lift"; to: 0; duration: 260; easing.type: Easing.InQuad }
                    }

                    function launch(): void {
                        if (!modelData.command.length)
                            return;
                        Niri.spawn(modelData.command);
                        if (modelData.match || modelData.appId) {
                            bounce.loops = 4;
                            bounce.restart();
                        }
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        enabled: !slot.modelData.separator
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onPressed: slot.modelData.panel ? root.panelRequested(slot.modelData.panel) : root.pressed()
                        onClicked: event => {
                            const wins = slot.windows;
                            if (event.button === Qt.RightButton) {
                                if (slot.modelData.secondary)
                                    Niri.spawn(slot.modelData.secondary);
                                else if (slot.modelData.match || slot.modelData.appId)
                                    menu.show(slot.modelData, slot.x + slot.width / 2);
                            } else if (event.button === Qt.MiddleButton || !wins.length) {
                                slot.launch();
                            } else {
                                // Focused already: take the one used longest ago, so
                                // repeated clicks visit every window.
                                Niri.focusWindow((wins[0].is_focused ? wins[wins.length - 1] : wins[0]).id);
                            }
                        }
                    }
                }
            }
        }
    }

    Menu {
        id: menu

        function show(entry: var, x: real): void {
            const windows = root.windowsOf(entry);
            rows = Apps.menuRows(entry.name, entry.appId ?? windows[0]?.app_id ?? DesktopEntries.applications.values.find(app => entry.match?.test(app.id))?.id ?? "", entry.command, windows);
            at = ((iconLayer.screen?.width ?? 0) - iconLayer.width) / 2 + x;
            open = true;
        }

        above: true
        gap: root.screenMargin + root.baseSize + 2 * root.verticalPadding + 8
    }
}
