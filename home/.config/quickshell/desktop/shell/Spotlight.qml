// Search in the style of macOS 26: a glass capsule with four round buttons
// beside it. Typing joins them into one panel with the results below.
// The glass changes size in single steps, never as an animation.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "calc.js" as Calc

Scope {
    id: root

    property bool open: false
    signal dismissed
    signal panelRequested(string name)
    signal shellAction(string name)

    readonly property string home: Quickshell.env("HOME")
    readonly property int barHeight: 60
    readonly property int fullWidth: 760
    readonly property int left: Math.round(((win.screen?.width ?? 2560) - fullWidth) / 2)
    readonly property int top: Math.round((win.screen?.height ?? 1440) * 0.22)

    property string mode: ""
    readonly property bool idle: !mode && !field.text && !field.preeditText
    readonly property var modes: [
        { key: "apps", symbol: "square_grid_2x2", name: "应用" },
        { key: "files", symbol: "folder", name: "文件" },
        { key: "actions", symbol: "bolt", name: "操作" },
        { key: "clipboard", symbol: "doc_on_clipboard", name: "剪贴板" }
    ]
    readonly property var modeInfo: modes.find(m => m.key === mode) ?? null

    readonly property var actions: [
        { symbol: "moon_stars", title: Theme.dark ? "切换到浅色外观" : "切换到深色外观", words: "深色 浅色 外观 主题 dark light theme", run: () => Quickshell.execDetached([home + "/.config/quickshell/desktop/tools/desktop-theme", "toggle"]) },
        { symbol: "lock", title: "锁定屏幕", words: "锁屏 lock", run: () => Quickshell.execDetached(["systemctl", "--user", "start", "desktop-lock.service"]) },
        { symbol: "camera_viewfinder", title: "截图", words: "截屏 screenshot", run: () => Niri.spawn([home + "/.local/bin/shot", "region"]) },
        { symbol: "square_pencil", title: "备忘录", words: "便签 memo note", run: () => root.shellAction("memo") },
        { symbol: "speaker_slash", title: "静音或取消静音", words: "声音 mute volume", run: () => Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]) },
        { symbol: "slider_horizontal_3", title: "控制中心", words: "control center", run: () => root.panelRequested("control") },
        { symbol: "bell", title: "通知与日历", words: "通知 日历 calendar notification", run: () => root.panelRequested("clock") },
        { symbol: "rectangle_dock", title: "显示或隐藏 Dock", words: "dock 程序坞", run: () => root.shellAction("dock") },
        { symbol: "menubar_rectangle", title: "显示或隐藏菜单栏", words: "顶栏 bar menu", run: () => root.shellAction("bar") }
    ]
    readonly property string query: field.text.trim()

    function appRow(app: var): var {
        return { icon: Apps.icon(app.id, app.icon), title: app.name, detail: app.comment || app.genericName, kind: "应用", run: () => Apps.launch(app) };
    }
    function fileRow(file: var): var {
        const cut = file.path.lastIndexOf("/");
        return { symbol: file.folder ? "folder" : "doc_text", title: file.path.slice(cut + 1), detail: file.path.slice(0, cut).replace(home, "~"), kind: file.folder ? "文件夹" : "文件", run: () => Niri.spawn(["xdg-open", file.path]) };
    }
    function actionRow(action: var): var {
        return { symbol: action.symbol, title: action.title, detail: "", kind: "操作", run: action.run };
    }
    function matching(text: string): var {
        const wanted = text.toLowerCase();
        return actions.filter(a => (a.title + " " + a.words).toLowerCase().includes(wanted));
    }

    readonly property var results: {
        const text = query;
        if (mode === "apps")
            return (text ? Apps.search(text) : Apps.favourites()).map(appRow);
        if (mode === "files")
            return files.found.map(fileRow);
        if (mode === "actions")
            return matching(text).map(actionRow);
        if (!text)
            return [];
        const rows = [];
        const sum = Calc.calculate(text);
        if (sum !== null)
            rows.push({ symbol: "plus_slash_minus", title: `= ${sum}`, detail: "按回车复制结果", kind: "计算器", run: () => Quickshell.execDetached(["wl-copy", "--", sum]) });
        for (const app of Apps.search(text).slice(0, 5))
            rows.push(appRow(app));
        for (const action of matching(text).slice(0, 2))
            rows.push(actionRow(action));
        for (const file of files.found.slice(0, 3))
            rows.push(fileRow(file));
        if (/^(https?:\/\/\S+|[\w-]+(\.[\w-]+)*\.[a-z]{2,}(:\d+)?(\/\S*)?)$/i.test(text)) {
            const url = /^https?:/i.test(text) ? text : `https://${text}`;
            rows.push({ symbol: "globe", title: `打开 ${url}`, detail: "", kind: "网址", run: () => Niri.spawn(["xdg-open", url]) });
        }
        rows.push({ symbol: "search", title: `在 Google 搜索“${text}”`, detail: "", kind: "网页", run: () => Niri.spawn(["xdg-open", "https://www.google.com/search?q=" + encodeURIComponent(text)]) });
        return rows;
    }
    onQueryChanged: { list.currentIndex = 0; list.positionViewAtBeginning(); }

    function run(row: var): void {
        if (!row)
            return;
        dismissed();
        row.run();
    }
    function enter(key: string): void {
        if (key === "clipboard") {
            panelRequested("clipboard");
            return;
        }
        mode = key;
        list.currentIndex = 0;
        field.forceActiveFocus();
        files.look();
    }

    onOpenChanged: {
        mode = "";
        field.clear();
        files.found = [];
        if (open)
            field.forceActiveFocus();
    }

    // Names below the home folder, newest first; hidden folders are left out.
    Process {
        id: files

        property var found: []
        property bool again: false

        function look(): void {
            const wanted = root.query;
            if (!root.open || (!wanted && root.mode !== "files") || (wanted.length < 2 && !/[^\x00-\x7f]/.test(wanted) && root.mode !== "files")) {
                found = [];
                return;
            }
            if (running) {
                again = true;
                return;
            }
            const pattern = "*" + wanted.replace(/[\\*?\[\]]/g, "\\$&") + "*";
            command = ["sh", "-c", 'timeout 3 find "$HOME" -mindepth 1 -maxdepth 7 \\( -name ".*" -o -name node_modules -o -name target -o -name __pycache__ \\) -prune -o -iname "$1" -printf "%T@\\t%y\\t%p\\n" 2>/dev/null | sort -rn | head -n 40', "sh", pattern];
            running = true;
        }
        stdout: StdioCollector {
            onStreamFinished: files.found = text.split("\n").filter(line => line).map(line => {
                const [, type, ...path] = line.split("\t");
                return { folder: type === "d", path: path.join("\t") };
            })
        }
        onExited: if (again) { again = false; look(); }
    }
    Timer { id: pause; interval: 90; onTriggered: files.look() }

    PanelWindow {
        id: win

        readonly property int rows: Math.min(root.results.length, 8)
        readonly property int listHeight: rows * 52 + (root.results.length > 8 ? 26 : 0)

        visible: root.open
        WlrLayershell.namespace: "shell-spotlight"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; left: true }
        margins { top: root.top; left: root.left }
        color: "transparent"
        implicitWidth: root.idle ? root.fullWidth - root.modes.length * (root.barHeight + 10) : root.fullWidth
        implicitHeight: root.barHeight + (rows ? listHeight + 20 : root.idle || !root.mode ? 0 : 60)

        Rectangle {
            anchors.fill: parent
            radius: root.barHeight / 2
            color: Theme.dark ? "#a61c1c1e" : "#ccf5f5f7"
            border { width: 1; color: Theme.line }
        }
        Symbol {
            x: 20
            width: 28
            height: root.barHeight
            text: root.modeInfo?.symbol ?? "search"
            size: 24
            color: root.mode ? Theme.accent : Theme.dim
        }
        TextInput {
            id: field
            x: 60
            width: parent.width - x - 64
            height: root.barHeight
            verticalAlignment: TextInput.AlignVCenter
            font { family: Theme.font; pixelSize: 22 }
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: "#ffffff"
            clip: true
            focus: true

            onTextChanged: pause.restart()
            Keys.onEscapePressed: root.dismissed()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onTabPressed: list.currentIndex = (list.currentIndex + 1) % Math.max(1, list.count)
            Keys.onPressed: event => {
                const number = event.key - Qt.Key_1;
                if (event.modifiers & Qt.ControlModifier && number >= 0 && number < root.modes.length) {
                    root.enter(root.modes[number].key);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Backspace && !field.text && root.mode) {
                    root.mode = "";
                    files.found = [];
                    event.accepted = true;
                }
            }
            onAccepted: root.run(root.results[list.currentIndex])

            Label {
                // Also hidden while the input method is composing.
                visible: !field.text && !field.preeditText
                height: parent.height
                text: root.modeInfo ? `搜索${root.modeInfo.name}` : "聚焦搜索"
                font.pixelSize: 22
                color: Theme.dim
            }
            // The rest of the best match, as in "saf|ari".
            Label {
                readonly property var best: root.results[list.currentIndex] ?? null
                readonly property bool continues: best !== null && best.title.toLowerCase().startsWith(field.text.toLowerCase())
                visible: field.text !== "" && !field.preeditText && best !== null && best.kind !== "网页" && best.kind !== "计算器"
                x: field.contentWidth + 1
                width: Math.max(0, parent.width - x)
                height: parent.height
                text: best ? (continues ? best.title.slice(field.text.length) : ` — ${best.title}`) : ""
                font.pixelSize: 22
                color: Theme.dim
                opacity: 0.75
            }
        }
        Image {
            readonly property string picture: root.query ? root.results[list.currentIndex]?.icon ?? "" : ""
            visible: picture !== ""
            x: parent.width - 52
            y: (root.barHeight - 34) / 2
            width: 34
            height: 34
            source: picture
            sourceSize: Qt.size(128, 128)
            mipmap: true
        }

        ListView {
            id: list
            x: 12
            y: root.barHeight + 6
            width: parent.width - 24
            height: win.listHeight
            clip: true
            model: root.results
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0

            delegate: Rectangle {
                id: row

                required property var modelData
                required property int index
                readonly property bool current: ListView.isCurrentItem

                width: list.width
                height: 52
                radius: 18
                color: current ? Theme.hover : "transparent"

                Image {
                    visible: source != ""
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36
                    height: 36
                    source: row.modelData.icon ?? ""
                    sourceSize: Qt.size(128, 128)
                    mipmap: true
                }
                Rectangle {
                    visible: !row.modelData.icon
                    x: 11
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    radius: 10
                    color: Theme.card
                    Symbol { anchors.fill: parent; text: row.modelData.symbol ?? ""; size: 19 }
                }
                Column {
                    x: 60
                    width: parent.width - x - 76
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Label { width: parent.width; text: row.modelData.title; font.pixelSize: 15; font.weight: Font.Medium }
                    Label { width: parent.width; visible: text; text: row.modelData.detail; font.pixelSize: 11; color: Theme.dim }
                }
                Label {
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    text: row.modelData.kind
                    font.pixelSize: 11
                    color: Theme.dim
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    // Not on enter: the list also appears under a resting pointer.
                    onPositionChanged: list.currentIndex = row.index
                    onClicked: root.run(row.modelData)
                }
            }
        }
        Label {
            visible: root.mode !== "" && !root.results.length && !files.running
            y: root.barHeight
            width: parent.width
            height: 44
            horizontalAlignment: Text.AlignHCenter
            text: "没有匹配的结果"
            color: Theme.dim
        }
    }

    Variants {
        model: root.modes

        PanelWindow {
            id: button

            required property var modelData
            readonly property int index: root.modes.findIndex(m => m.key === modelData.key)

            screen: win.screen
            visible: root.open && root.idle
            WlrLayershell.namespace: "shell-spotlight"
            WlrLayershell.layer: WlrLayer.Overlay
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; left: true }
            margins { top: root.top; left: root.left + root.fullWidth - (root.modes.length - index) * (root.barHeight + 10) + 10 }
            color: "transparent"
            implicitWidth: root.barHeight
            implicitHeight: root.barHeight

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Theme.dark ? "#a61c1c1e" : "#ccf5f5f7"
                border { width: 1; color: Theme.line }
            }
            Rectangle { anchors { fill: parent; margins: 5 } radius: width / 2; color: Theme.hover; visible: area.containsMouse }
            Symbol { anchors.fill: parent; text: button.modelData.symbol; size: 24 }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onPressed: root.enter(button.modelData.key) }
        }
    }
}
