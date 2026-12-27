pragma Singleton
// Windows and workspaces, kept current by niri's event stream.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var windows: []
    property var workspaces: []
    readonly property var focused: windows.find(w => w.is_focused) ?? null

    function action(...args): void {
        Quickshell.execDetached(["niri", "msg", "action", ...args]);
    }
    // niri starts programs in their own scope, so they outlive this shell.
    // `var`, because an array passed as list<string> from another file arrives empty.
    function spawn(command: var): void {
        action("spawn", "--", ...command);
    }
    function focusWindow(id: int): void {
        action("focus-window", "--id", String(id));
    }

    function handle(event: var): void {
        if (event.WorkspacesChanged) {
            workspaces = event.WorkspacesChanged.workspaces.slice().sort((a, b) => a.idx - b.idx);
        } else if (event.WorkspaceActivated) {
            const { id, focused } = event.WorkspaceActivated;
            const output = workspaces.find(w => w.id === id)?.output;
            workspaces = workspaces.map(w => Object.assign({}, w, {
                is_active: w.output === output ? w.id === id : w.is_active,
                is_focused: focused ? w.id === id : w.is_focused
            }));
        } else if (event.WindowsChanged) {
            windows = event.WindowsChanged.windows;
        } else if (event.WindowOpenedOrChanged) {
            const win = event.WindowOpenedOrChanged.window;
            const others = windows.filter(w => w.id !== win.id);
            windows = (win.is_focused ? others.map(w => Object.assign({}, w, { is_focused: false })) : others).concat(win);
        } else if (event.WindowClosed) {
            windows = windows.filter(w => w.id !== event.WindowClosed.id);
        } else if (event.WindowFocusChanged) {
            const id = event.WindowFocusChanged.id;
            windows = windows.map(w => Object.assign({}, w, { is_focused: w.id === id }));
        } else if (event.WindowFocusTimestampChanged) {
            const { id, focus_timestamp } = event.WindowFocusTimestampChanged;
            windows = windows.map(w => w.id === id ? Object.assign({}, w, { focus_timestamp }) : w);
        }
    }

    Socket {
        path: Quickshell.env("NIRI_SOCKET")
        connected: true
        parser: SplitParser { onRead: line => root.handle(JSON.parse(line)) }
        onConnectedChanged: if (connected) {
            write('"EventStream"\n');
            flush();
        }
    }
}
