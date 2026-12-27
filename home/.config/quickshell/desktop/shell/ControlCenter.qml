import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Popup {
    id: root
    panelWidth: 344
    rightMargin: 10

    readonly property string home: Quickshell.env("HOME")
    property var stats: ({ cpu: 0, memory: 0, gpu: 0, mouse: "" })
    property string connection: "未连接"
    property int updates: -1

    component Tile: Rectangle {
        id: tile
        property string symbol
        property string title
        property string status
        property bool on: false
        property color onColor: Theme.accent
        signal clicked

        Layout.fillWidth: true
        implicitHeight: 62
        radius: 18
        color: tileMouse.containsMouse ? Theme.hover : Theme.card
        Behavior on color { ColorAnimation { duration: Theme.quick } }

        Rectangle {
            id: badge
            x: 11
            anchors.verticalCenter: parent.verticalCenter
            width: 38
            height: 38
            radius: 19
            color: tile.on ? tile.onColor : Theme.hover
            Behavior on color { ColorAnimation { duration: Theme.quick } }
            Symbol { anchors.centerIn: parent; text: tile.symbol; size: 20; color: tile.on ? "#ffffff" : Theme.text }
        }
        Column {
            anchors { left: badge.right; right: parent.right; leftMargin: 10; rightMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 2
            Label { width: parent.width; text: tile.title; font.weight: Font.DemiBold }
            Label { width: parent.width; text: tile.status; font.pixelSize: 11; color: Theme.dim }
        }
        MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true; onClicked: tile.clicked() }
    }

    component Meter: Column {
        property string name
        property int percent
        Layout.fillWidth: true
        spacing: 6
        Row {
            spacing: 2
            Label { text: percent; font.pixelSize: 22; font.weight: Font.DemiBold }
            Label { text: "%"; font.pixelSize: 11; color: Theme.dim; anchors.bottom: parent.bottom; anchors.bottomMargin: 4 }
        }
        Rectangle {
            width: parent.width
            height: 4
            radius: 2
            color: Theme.hover
            Rectangle {
                width: parent.width * percent / 100
                height: 4
                radius: 2
                color: percent > 85 ? Theme.red : Theme.accent
                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            }
        }
        Label { text: name; font.pixelSize: 11; color: Theme.dim }
    }

    ColumnLayout {
        width: parent.width
        spacing: 10

        GridLayout {
            columns: 2
            columnSpacing: 10
            rowSpacing: 10
            uniformCellWidths: true

            Tile {
                symbol: "globe"; title: "网络"; status: root.connection; on: root.connection !== "未连接"
                onClicked: { root.dismissed(); Niri.spawn(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center", "network"]); }
            }
            Tile {
                symbol: "moon_fill"; title: "勿扰模式"; status: Notifications.quiet ? "已开启" : "关闭"; on: Notifications.quiet; onColor: "#5e5ce6"
                onClicked: Notifications.quiet = !Notifications.quiet
            }
            Tile {
                symbol: "circle_righthalf_fill"; title: "深色模式"; status: Theme.dark ? "已开启" : "关闭"; on: Theme.dark
                onClicked: Quickshell.execDetached([root.home + "/.config/quickshell/desktop/tools/desktop-theme", "toggle"])
            }
            Tile {
                symbol: "eye_fill"; title: "保持唤醒"; status: awake.running ? "不会熄屏" : "关闭"; on: awake.running; onColor: "#ff9f0a"
                onClicked: awake.running = !awake.running
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 74
            radius: 18
            color: Theme.card
            Label { x: 14; y: 10; text: "声音"; font.weight: Font.DemiBold }
            Label { anchors { right: parent.right; rightMargin: 14 } y: 10; text: Audio.muted ? "静音" : `${Math.round(Audio.volume * 100)}%`; color: Theme.dim; font.pixelSize: 12 }
            IconButton { x: 8; y: 34; symbol: Audio.symbol; size: 18; onClicked: Audio.toggleMute() }
            Slider {
                anchors { left: parent.left; right: parent.right; leftMargin: 46; rightMargin: 48 }
                y: 39
                value: Audio.muted ? 0 : Audio.volume
                onMoved: value => Audio.set(value)
            }
            IconButton { anchors { right: parent.right; rightMargin: 8 } y: 34; symbol: "ellipsis"; size: 18; onClicked: { root.dismissed(); Niri.spawn(["pavucontrol"]); } }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 64
            radius: 18
            color: Theme.card
            visible: Media.player !== null
            Artwork { x: 10; y: 10; width: 44; height: 44; radius: 9 }
            Column {
                x: 64
                width: parent.width - x - 116
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Label { width: parent.width; text: Media.player?.trackTitle ?? ""; font.weight: Font.DemiBold }
                Label { width: parent.width; text: Media.player?.trackArtist ?? ""; font.pixelSize: 11; color: Theme.dim }
            }
            Row {
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                IconButton { symbol: "backward_fill"; onClicked: Media.player.previous() }
                IconButton { symbol: Media.player?.isPlaying ? "pause_fill" : "play_fill"; size: 20; onClicked: Media.player.togglePlaying() }
                IconButton { symbol: "forward_fill"; onClicked: Media.player.next() }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 88
            radius: 18
            color: statMouse.containsMouse ? Theme.hover : Theme.card
            RowLayout {
                anchors { fill: parent; margins: 14 }
                spacing: 16
                uniformCellSizes: true
                Meter { name: "处理器"; percent: root.stats.cpu }
                Meter { name: "内存"; percent: root.stats.memory }
                Meter { name: "显卡"; percent: root.stats.gpu }
            }
            MouseArea { id: statMouse; anchors.fill: parent; hoverEnabled: true; onClicked: { root.dismissed(); Niri.spawn(["missioncenter"]); } }
        }

        RowLayout {
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Rectangle {
                implicitWidth: updateText.implicitWidth + 20
                implicitHeight: 24
                radius: 12
                color: !root.updates ? "transparent" : updateMouse.containsMouse ? Theme.accent : Theme.card
                Label {
                    id: updateText
                    anchors.centerIn: parent
                    text: root.updates < 0 ? "正在检查更新…" : root.updates ? `更新 ${root.updates} 个软件` : "软件已是最新"
                    font.pixelSize: 11
                    color: !root.updates ? Theme.dim : updateMouse.containsMouse ? "white" : Theme.text
                }
                MouseArea {
                    id: updateMouse
                    anchors.fill: parent
                    enabled: root.updates !== 0
                    hoverEnabled: true
                    onClicked: { root.dismissed(); Niri.spawn([`${Quickshell.env("HOME")}/.config/quickshell/desktop/tools/system-update`]); }
                }
            }
            Item { Layout.fillWidth: true }
            Label { visible: root.stats.mouse !== ""; text: `鼠标电量 ${root.stats.mouse}%`; font.pixelSize: 11; color: Theme.dim }
        }
    }

    Process { id: awake; command: ["systemd-inhibit", "--what=idle:sleep", "--who=桌面", "--why=保持唤醒", "sleep", "infinity"] }

    // Prints one JSON line every two seconds while the panel is open.
    Process {
        running: root.open
        command: ["python3", "-u", Quickshell.shellPath("stats.py")]
        stdout: SplitParser {
            onRead: line => {
                const data = JSON.parse(line);
                root.stats = data;
                root.connection = data.connection || "未连接";
            }
        }
    }
    Process {
        id: check
        command: ["sh", "-c", "{ checkupdates; yay -Qua; } 2>/dev/null | wc -l"]
        stdout: StdioCollector { onStreamFinished: root.updates = Number(text) }
    }
    onOpenChanged: if (open && !check.running) check.running = true
}
