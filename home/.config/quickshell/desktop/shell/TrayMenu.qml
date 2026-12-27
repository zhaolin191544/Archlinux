// The menu a tray program publishes, drawn like the rest of the desktop.
// Submenus replace the list, with a row that leads back.
import QtQuick
import Quickshell

Menu {
    id: root

    property var item: null
    property var trail: []
    // Rows added by the desktop itself, above the program's own.
    readonly property var own: item && !item.onlyMenu && !trail.length && !/fcitx/i.test(item.id)
        ? [{ text: `打开 ${item.title || item.tooltipTitle || item.id}`, symbol: "macwindow", run: () => item.activate() }] : []

    gap: 36
    onOpenChanged: if (!open) trail = []

    function show(target: var, x: real): void {
        item = target;
        trail = [];
        at = x;
        open = true;
    }

    // The names macOS gives these input sources.
    readonly property var inputNames: /fcitx/i.test(item?.id ?? "") ? { "键盘 - 英语（美国）": "ABC", "中州韵": "简体拼音" } : ({})
    readonly property var published: levels[trail.length].children.values.map(entry => entry.isSeparator ? { separator: true } : {
        text: inputNames[entry.text] ?? entry.text.replace(/_(?!_)/g, ""),
        enabled: entry.enabled,
        checked: entry.checkState !== Qt.Unchecked,
        submenu: entry.hasChildren && trail.length < 3,
        run: () => entry.hasChildren ? root.trail = root.trail.concat(entry) : entry.triggered()
    })
    rows: {
        const list = [];
        if (trail.length)
            list.push({ text: "返回", symbol: "chevron_left", submenu: true, run: () => root.trail = root.trail.slice(0, -1) }, { separator: true });
        list.push(...own);
        if (own.length && published.length)
            list.push({ separator: true });
        // No separators at the ends or doubled.
        for (const row of published)
            if (!row.separator || (list.length && !list[list.length - 1].separator))
                list.push(row);
        while (list.length && list[list.length - 1].separator)
            list.pop();
        return list;
    }

    // Each level stays open: closing one frees the entries of the next.
    readonly property var levels: [first, second, third, fourth]
    QsMenuOpener { id: first; menu: root.open ? root.item?.menu ?? null : null }
    QsMenuOpener { id: second; menu: root.trail[0] ?? null }
    QsMenuOpener { id: third; menu: root.trail[1] ?? null }
    QsMenuOpener { id: fourth; menu: root.trail[2] ?? null }
}
