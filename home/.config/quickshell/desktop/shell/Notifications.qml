pragma Singleton
// The desktop's notification service. Banners are shown for a moment; the
// notifications stay in the clock panel until read or cleared.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    property bool quiet: false
    // True while the list is in view, where banners would only repeat it.
    property bool listShown: false
    onListShownChanged: if (listShown) { banners = []; unread = false; }

    property var banners: []
    property bool unread: false
    readonly property var list: server.trackedNotifications.values.slice().reverse()
    onListChanged: if (!list.length) unread = false

    property var arrival: ({})

    function when(item: var, now: date): string {
        const minutes = Math.floor((now - (arrival[item?.id] ?? now)) / 60000);
        return minutes < 1 ? "现在" : minutes < 60 ? `${minutes}分钟前` : minutes < 1440 ? `${Math.floor(minutes / 60)}小时前` : `${Math.floor(minutes / 1440)}天前`;
    }
    function show(item: var): void {
        arrival = Object.assign({}, arrival, { [item.id]: new Date() });
        if (listShown)
            return;
        unread = true;
        if ((!quiet || item.urgency === NotificationUrgency.Critical) && !banners.includes(item))
            banners = [item, ...banners].slice(0, 4);
    }
    function hide(item: var): void {
        banners = banners.filter(other => other !== item);
    }
    function expire(item: var): void {
        hide(item);
        if (item?.transient)
            item.expire();
    }
    function clear(): void {
        for (const item of list)
            item.dismiss();
    }
    function open(item: var): void {
        const action = item.actions.find(a => a.identifier === "default");
        if (action) {
            action.invoke();
        } else {
            const names = [item.desktopEntry, item.appName].filter(n => n).map(n => n.toLowerCase());
            const win = Niri.windows.find(w => names.includes((w.app_id ?? "").toLowerCase()));
            if (win)
                Niri.focusWindow(win.id);
        }
        // Invoking may have closed it already.
        if (list.includes(item))
            item.dismiss();
    }
    function appIcon(item: var): string {
        const id = item?.desktopEntry || item?.appName || "";
        const entry = DesktopEntries.heuristicLookup(id);
        return Apps.icon(entry?.id ?? id, item?.appIcon || entry?.icon || "dialog-information");
    }

    NotificationServer {
        id: server
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: item => {
            item.tracked = true;
            item.closed.connect(() => root.hide(item));
            // A program may replace the text of one it has sent before.
            item.summaryChanged.connect(() => root.show(item));
            item.bodyChanged.connect(() => root.show(item));
            root.show(item);
            for (const old of root.list.slice(60))
                old.dismiss();
        }
    }
}
