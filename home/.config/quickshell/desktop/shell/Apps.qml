pragma Singleton
// Installed programs: search, icons and launching.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property var pinned: [
        { name: "启动台", icon: "launcher", panel: "launchpad", command: [] },
        { name: "文件", icon: "files", match: /^bennu$/, command: ["bennu", "--toggle"] },
        { name: "Chrome", icon: "chrome", match: /google-chrome/i, command: ["google-chrome-stable"] },
        { name: "Brave", icon: "brave", match: /brave/i, command: ["brave"] },
        { name: "Telegram", icon: "telegram", match: /telegram/i, command: ["Telegram"] },
        { name: "微信", icon: "wechat", match: /wechat|weixin/i, command: ["/opt/wechat/wechat"] },
        { name: "终端", icon: "terminal", match: /^kitty$/, command: ["kitty"] },
        { name: "代码编辑器", icon: "neovim", match: /^glass-editor$/, command: [home + "/.config/quickshell/desktop/tools/glass-editor"] },
        { name: "Zed", icon: "zed", match: /zed/i, command: ["zeditor"] },
        { name: "Obsidian", icon: "obsidian", match: /obsidian/i, command: ["obsidian"] },
        { name: "Typora", icon: "typora", match: /typora/i, command: ["typora"] },
        { name: "Spotify", icon: "spotify", match: /spotify/i, command: ["spotify"] },
        { name: "VS Code", icon: "vscode", match: /^code$|vscode/i, command: ["code"] },
        { name: "系统设置", icon: "settings", match: /org\.gnome\.Settings|gnome-control-center/, command: ["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center"] },
        { name: "Tailscale", icon: "tailscale", match: /tailscale/i, command: [home + "/.local/bin/tailscale-status"] }
    ]

    readonly property var all: DesktopEntries.applications.values
        .filter(app => app.name && !app.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))
        .map(app => ({
            app,
            words: [app.name, app.command[0]?.split("/").pop(), app.genericName, ...app.keywords].filter(w => w).map(w => w.toLowerCase()),
            initials: app.name.toLowerCase().split(/[\s_-]+/).map(w => w[0] ?? "").join("")
        }))

    function rank(item: var, query: string): int {
        let best = 9;
        for (const word of item.words) {
            if (word.startsWith(query))
                return 0;
            if (word.split(/[\s_-]+/).some(part => part.startsWith(query)))
                best = Math.min(best, 1);
            else if (word.includes(query))
                best = Math.min(best, 2);
        }
        return best === 9 && query.length > 1 && item.initials.startsWith(query) ? 3 : best;
    }
    // Best match first; equal matches by how often they are opened.
    function search(text: string): var {
        const query = text.trim().toLowerCase();
        if (!query)
            return all.map(item => item.app);
        const counts = history.counts;
        return all.map(item => ({ app: item.app, rank: rank(item, query), count: counts[item.app.id + ".desktop"] ?? 0 }))
            .filter(hit => hit.rank < 9)
            .sort((a, b) => a.rank - b.rank || b.count - a.count)
            .map(hit => hit.app);
    }

    // Those opened most often, then the rest by name.
    function favourites(): var {
        const counts = history.counts;
        return all.map(item => item.app).sort((a, b) => (counts[b.id + ".desktop"] ?? 0) - (counts[a.id + ".desktop"] ?? 0));
    }

    function launch(app: var): void {
        const key = app.id + ".desktop";
        history.counts = Object.assign({}, history.counts, { [key]: (history.counts[key] ?? 0) + 1 });
        file.setText(JSON.stringify(history.counts));
        const command = Array.from(app.command);
        Niri.spawn(app.runInTerminal ? ["kitty", ...command] : command);
    }

    // Rows for the menu of a program: its windows, its own actions, then quitting.
    function menuRows(name: string, id: string, command: var, windows: var): var {
        const rows = windows.map(w => ({ text: w.title || name, checked: w.is_focused, run: () => Niri.focusWindow(w.id) }));
        const add = group => {
            if (rows.length && group.length)
                rows.push({ separator: true });
            rows.push(...group);
        };
        const entry = id ? DesktopEntries.heuristicLookup(id) : null;
        const actions = (entry?.actions ?? []).filter(a => a.name).map(a => ({ text: a.name, run: () => Niri.spawn(Array.from(a.command)) }));
        const start = command?.length ? command : entry ? Array.from(entry.command) : [];
        // Many programs list "new window" among their actions already.
        if (start.length && !actions.some(a => /新.*窗口|new.*window/i.test(a.text)))
            actions.unshift({ text: windows.length ? "打开新窗口" : "打开", symbol: "plus", run: () => Niri.spawn(start) });
        add(actions);
        const front = windows.find(w => w.is_focused) ?? windows[0];
        if (front) {
            const on = (action, ...rest) => () => Niri.action(action, "--id", String(front.id), ...rest);
            add([
                { text: "全屏", symbol: "arrow_up_left_arrow_down_right", run: on("fullscreen-window") },
                { text: front.is_floating ? "取消浮动" : "浮动窗口", symbol: "macwindow", run: on("toggle-window-floating") }
            ]);
            add([{ text: windows.length > 1 ? `退出（关闭 ${windows.length} 个窗口）` : "退出", symbol: "xmark", run: () => windows.forEach(w => Niri.action("close-window", "--id", String(w.id))) }]);
        }
        return rows;
    }

    // The Dock's own tile if there is one, else the icon theme.
    function icon(id: string, name: string): string {
        const tile = pinned.find(p => p.match?.test(id));
        if (tile)
            return Qt.resolvedUrl(`icons/dock/${tile.icon}.png`);
        if (/^(file|image|https?):/.test(name))
            return name;
        return name.startsWith("/") ? `file://${name}` : Quickshell.iconPath(name || "application-x-executable", "application-x-executable");
    }

    QtObject {
        id: history
        property var counts: ({})
    }
    // Shared with the earlier glass-spotlight, so its history carries over.
    FileView {
        id: file
        path: `${Quickshell.env("HOME")}/.cache/glass-spotlight.json`
        printErrors: false
        onLoaded: {
            try {
                history.counts = JSON.parse(text());
            } catch (error) {
                console.warn("ignoring unreadable launch history");
            }
        }
    }
}
