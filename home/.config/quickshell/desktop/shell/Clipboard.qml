// Clipboard history from cliphist: type to filter, Enter copies, Shift+Delete
// removes an entry.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool open: false
    signal dismissed

    property var entries: []
    readonly property var shown: {
        const query = field.text.trim().toLowerCase();
        return query ? entries.filter(entry => entry.text.toLowerCase().includes(query)) : entries;
    }
    onShownChanged: list.currentIndex = 0

    function copy(entry: var): void {
        dismissed();
        if (entry)
            Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", entry.id]);
    }
    function remove(entry: var): void {
        if (!entry)
            return;
        const index = list.currentIndex;
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\n" "$1" | cliphist delete', "sh", entry.line]);
        entries = entries.filter(other => other !== entry);
        list.currentIndex = Math.min(index, shown.length - 1);
    }

    visible: open
    onOpenChanged: {
        entries = [];
        if (!open)
            return;
        field.clear();
        field.forceActiveFocus();
        load.running = true;
    }

    WlrLayershell.namespace: "shell-spotlight"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    margins.top: Math.round((screen?.height ?? 1440) * 0.22)
    color: "transparent"
    implicitWidth: 760
    implicitHeight: 580

    Process {
        id: load
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.entries = text.split("\n").filter(line => line).map(line => {
                const [id, ...rest] = line.split("\t");
                const text = rest.join(" ").trim();
                const picture = text.match(/^\[\[ binary data (.+?) (\w+) (\d+)x(\d+) \]\]$/);
                return { id, line, picture: picture !== null, text: picture ? `图片 ${picture[3]} × ${picture[4]}，${picture[1]}` : text };
            })
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 30
        color: Theme.dark ? "#a61c1c1e" : "#ccf5f5f7"
        border { width: 1; color: Theme.line }
    }
    Symbol { x: 22; width: 26; height: 64; text: "doc_on_clipboard"; size: 22; color: Theme.dim }
    TextInput {
        id: field
        x: 62
        width: parent.width - x - 22
        height: 64
        verticalAlignment: TextInput.AlignVCenter
        font { family: Theme.font; pixelSize: 20 }
        color: Theme.text
        selectionColor: Theme.accent
        clip: true
        focus: true

        Keys.onEscapePressed: root.dismissed()
        Keys.onUpPressed: list.decrementCurrentIndex()
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Delete && event.modifiers & Qt.ShiftModifier) {
                root.remove(root.shown[list.currentIndex]);
                event.accepted = true;
            }
        }
        onAccepted: root.copy(root.shown[list.currentIndex])

        Label { visible: !field.text && !field.preeditText; height: parent.height; text: "搜索剪贴板"; font.pixelSize: 20; color: Theme.dim }
    }
    Rectangle { x: 16; y: 64; width: parent.width - 32; height: 1; color: Theme.line }

    ListView {
        id: list
        anchors { fill: parent; topMargin: 73; bottomMargin: 36; leftMargin: 12; rightMargin: 12 }
        clip: true
        model: root.shown
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool current: ListView.isCurrentItem
            width: list.width
            height: 40
            radius: 18
            color: current ? Theme.hover : area.containsMouse ? Theme.hover : "transparent"

            Symbol { x: 12; width: 24; height: parent.height; text: row.modelData.picture ? "photo" : "text_alignleft"; size: 16; color: Theme.dim }
            Label { x: 48; width: parent.width - x - 48; height: parent.height; text: row.modelData.text; color: Theme.text }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.copy(row.modelData) }
            IconButton {
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: 26
                height: 26
                visible: area.containsMouse || row.current
                symbol: "trash"
                size: 14
                onClicked: root.remove(row.modelData)
            }
        }
    }
    Label { visible: !root.shown.length && !load.running; anchors.centerIn: list; text: root.entries.length ? "没有匹配的记录" : "剪贴板是空的"; color: Theme.dim }
    Label { x: 24; anchors { bottom: parent.bottom; bottomMargin: 12 } text: "回车复制    Shift+Delete 删除"; font.pixelSize: 11; color: Theme.dim }
}
