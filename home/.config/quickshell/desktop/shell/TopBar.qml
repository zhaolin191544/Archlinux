// Edge-to-edge menu bar. Text and symbols only, one colour.
import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import QtQuick.Effects

PanelWindow {
    id: bar

    property string openPanel
    signal toggled(string panel)
    signal pressed

    WlrLayershell.namespace: "shell-bar"
    WlrLayershell.layer: WlrLayer.Top
    anchors { top: true; left: true; right: true }
    implicitHeight: 32
    color: Theme.bar

    component Item_: Rectangle {
        id: item

        property string panel
        property string symbol
        property string text
        property int symbolSize: 17
        property color symbolColor: Theme.text
        property int weight: Font.Medium
        property int maxText: 260
        signal clicked(var event)
        signal scrolled(int steps)

        anchors.verticalCenter: parent?.verticalCenter
        width: content.width + 16
        height: 24
        radius: 7
        color: (panel && bar.openPanel === panel) || area.containsMouse ? Theme.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.quick } }

        Row {
            id: content
            anchors.centerIn: parent
            spacing: 6

            Symbol {
                visible: item.symbol
                height: 24
                text: item.symbol
                size: item.symbolSize
                color: item.symbolColor
            }
            Label {
                visible: item.text
                height: 24
                width: Math.min(implicitWidth, item.maxText)
                text: item.text
                font.weight: item.weight
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            // Menus open on press, as on macOS. It is also required: pressing takes
            // the keyboard focus from an open panel, and Qt then cancels the click.
            onPressed: bar.toggled(item.panel)
            onClicked: event => { if (!item.panel) item.clicked(event); }
            onWheel: event => item.scrolled(event.angleDelta.y > 0 ? 1 : -1)
        }
    }

    // Names for windows whose app id is not presentable.
    function appName(win: var): string {
        DesktopEntries.applications.values.length; // look again once loaded
        if (!win)
            return "桌面";
        const known = { "com.anthropic.Claude": "Claude", bennu: "文件", kitty: "终端" };
        return known[win.app_id] ?? DesktopEntries.heuristicLookup(win.app_id ?? "")?.name ?? win.app_id ?? "";
    }

    Row {
        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
        height: parent.height
        spacing: 2

        Item_ { panel: "apple"; symbol: "logo_apple"; symbolSize: 18 }
        Item_ {
            id: appItem
            // An open menu takes the focus from the window; its name stays.
            property var win: null
            readonly property var focused: Niri.focused
            onFocusedChanged: if (!appMenu.open && !trayMenu.open) win = focused
            Component.onCompleted: win = focused
            text: bar.appName(win)
            weight: Font.Bold
            onClicked: {
                if (!win)
                    return;
                bar.pressed();
                const tile = Apps.pinned.find(p => p.match?.test(win.app_id ?? ""));
                appMenu.rows = Apps.menuRows(text, win.app_id ?? "", tile?.command ?? [], Niri.windows.filter(w => w.app_id === win.app_id).map(w => Object.assign({}, w, { is_focused: w.id === win.id })));
                appMenu.at = mapToItem(null, 0, 0).x;
                appMenu.open = true;
            }
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 8
            spacing: 6

            Repeater {
                model: Niri.workspaces.filter(w => w.output === bar.screen?.name)

                Rectangle {
                    required property var modelData
                    width: modelData.is_active ? 20 : 8
                    height: 8
                    radius: 4
                    color: Theme.text
                    opacity: modelData.is_active ? 0.95 : modelData.active_window_id ? 0.55 : 0.28
                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    MouseArea {
                        anchors { fill: parent; margins: -6 }
                        onPressed: Niri.action("focus-workspace", String(parent.modelData.idx))
                    }
                }
            }
        }
    }

    Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        height: parent.height
        spacing: 2

        Item_ {
            visible: Media.player !== null
            panel: "media"
            symbol: Media.player?.isPlaying ? "music_note_2" : "pause_fill"
            symbolSize: 15
            text: Media.lyric || (Media.player?.trackTitle ?? "")
            weight: Font.Normal
            onScrolled: steps => steps > 0 ? Media.player.next() : Media.player.previous()
        }

        Row {
            id: tray
            property bool expanded: false
            readonly property var items: SystemTray.items.values.filter(i => !/fcitx/i.test(i.id))
            visible: items.length > 0
            anchors.verticalCenter: parent.verticalCenter

            Item_ {
                symbol: tray.expanded ? "chevron_right" : "chevron_left"
                symbolSize: 13
                onClicked: tray.expanded = !tray.expanded
            }
            Row {
                visible: tray.expanded
                Repeater {
                    model: tray.items
                    Rectangle {
                        id: trayItem
                        required property var modelData
                        width: 28
                        height: 24
                        radius: 7
                        color: trayMouse.containsMouse ? Theme.hover : "transparent"

                        Image {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: trayItem.modelData.icon
                            sourceSize: Qt.size(32, 32)
                            layer.enabled: true
                            layer.effect: MultiEffect { saturation: -1; brightness: Theme.dark ? 0.35 : -0.2 }
                        }
                        MouseArea {
                            id: trayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: event => {
                                const item = trayItem.modelData;
                                if (event.button === Qt.LeftButton && !item.onlyMenu)
                                    return item.activate();
                                bar.pressed();
                                trayMenu.show(item, trayItem.mapToItem(null, 0, 0).x);
                            }
                        }
                    }
                }
            }
        }

        // The input menu: fcitx5 publishes its current engine through the tray icon.
        Item_ {
            id: imItem
            readonly property var im: SystemTray.items.values.find(i => /fcitx/i.test(i.id)) ?? null
            readonly property bool latin: /keyboard|-us|latin/i.test(im?.icon ?? "")
            visible: im !== null
            width: 36
            onClicked: event => {
                if (event.button === Qt.MiddleButton)
                    return Niri.spawn(["fcitx5-remote", "-t"]);
                bar.pressed();
                trayMenu.show(im, mapToItem(null, 0, 0).x);
            }

            Rectangle {
                anchors.centerIn: parent
                width: 20
                height: 16
                radius: 4
                color: Theme.text
                Text {
                    anchors.centerIn: parent
                    text: imItem.latin ? "A" : "拼"
                    font { family: "Noto Sans CJK SC"; pixelSize: 12; weight: Font.Bold }
                    color: Theme.dark ? "#1c1c1e" : "#ffffff"
                }
            }
        }
        Item_ {
            readonly property var devices: Networking.devices.values
            readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi && d.connected)
            readonly property bool wired: devices.some(d => d.type === DeviceType.Wired && d.connected)
            symbol: wired ? "desktopcomputer" : wifi ? "wifi" : "wifi_slash"
            onClicked: Niri.spawn(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center", "network"])
        }
        Item_ {
            symbol: Audio.symbol
            onClicked: event => event.button === Qt.MiddleButton ? Audio.toggleMute() : bar.toggled("control")
            onScrolled: steps => Audio.set(Audio.volume + steps * 0.05)
        }
        Item_ { panel: "control"; symbol: "slider_horizontal_3" }
        Item_ {
            readonly property var now: Weather.home?.current ?? null
            readonly property var look: now ? Weather.describe(now.weather_code, now.is_day === 1) : null
            visible: now !== null
            panel: "weather"
            symbol: look?.symbol ?? ""
            text: now ? `${Math.round(now.temperature_2m)}°` : ""
        }
        Item_ {
            panel: "clock"
            Rectangle {
                visible: Notifications.unread
                anchors { right: parent.right; top: parent.top; margins: 1 }
                width: 7
                height: 7
                radius: 4
                color: Theme.red
            }
            text: Qt.formatDateTime(clock.date, "M月d日 ") + "周" + "日一二三四五六"[clock.date.getDay()] + Qt.formatDateTime(clock.date, "  HH:mm")
        }
    }
    Menu { id: appMenu; gap: 36; onOpenChanged: if (!open) refocus.restart() }
    TrayMenu { id: trayMenu; onOpenChanged: if (!open) refocus.restart() }
    Timer { id: refocus; interval: 200; onTriggered: appItem.win = Niri.focused }
    SystemClock { id: clock; precision: SystemClock.Minutes }
}
