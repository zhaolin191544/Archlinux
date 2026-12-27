// The to-do board. It stays open beside the windows until it is put away.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool open: false
    signal dismissed

    readonly property var columns: [
        { key: "todo", name: "待办", colour: "#ff9f0a" },
        { key: "doing", name: "进行中", colour: "#0a84ff" },
        { key: "done", name: "完成", colour: "#30d158" }
    ]
    property var board: ({ todo: [], doing: [], done: [] })

    // Copies the board, lets `edit` change the copy, and saves it.
    function change(edit: var): void {
        const next = { todo: board.todo.slice(), doing: board.doing.slice(), done: board.done.slice() };
        edit(next);
        board = next;
        file.setText(JSON.stringify(next, null, 2));
    }

    // Written in the same format by the earlier glass-memo.
    FileView {
        id: file
        path: `${Quickshell.env("HOME")}/.local/share/glass-memo/todos.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text());
                root.board = { todo: data.todo ?? [], doing: data.doing ?? [], done: data.done ?? [] };
            } catch (error) {
                console.warn("memo file is unreadable, keeping what is shown");
            }
        }
    }

    property real progress: 0
    Behavior on progress { NumberAnimation { duration: Theme.panel; easing.type: Easing.OutCubic } }
    onBackingWindowVisibleChanged: if (backingWindowVisible) progress = Qt.binding(() => root.open ? 1 : 0)
    visible: open || progress > 0
    onOpenChanged: if (open) field.forceActiveFocus()

    WlrLayershell.namespace: "shell-panel"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusiveZone: 0
    anchors { top: true; right: true; bottom: true }
    margins { top: 8; right: 10; bottom: 8 }
    color: "transparent"
    implicitWidth: 350

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Theme.glass
        border { width: 1; color: Theme.line }
    }
    Item {
        anchors { fill: parent; margins: 16 }
        opacity: root.progress
        Keys.onEscapePressed: root.dismissed()

        Label { height: 28; text: "备忘录"; font.pixelSize: 19; font.weight: Font.Bold }
        IconButton { anchors.right: parent.right; width: 28; height: 28; symbol: "xmark"; size: 13; onClicked: root.dismissed() }

        Rectangle {
            id: box
            y: 42
            width: parent.width
            height: 38
            radius: 12
            color: Theme.card
            border { width: field.activeFocus ? 1 : 0; color: Theme.accent }
            Symbol { x: 10; width: 18; height: parent.height; text: "plus"; size: 15; color: Theme.dim }
            TextInput {
                id: field
                x: 38
                width: parent.width - x - 12
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                font { family: Theme.font; pixelSize: 14 }
                color: Theme.text
                selectionColor: Theme.accent
                clip: true
                onAccepted: {
                    const text = field.text.trim();
                    if (text)
                        root.change(board => board.todo.push(text));
                    clear();
                }
                Label { visible: !field.text && !field.preeditText; height: parent.height; text: "添加待办，回车确认"; font.pixelSize: 14; color: Theme.dim }
            }
        }

        Flickable {
            anchors { left: parent.left; right: parent.right; top: box.bottom; bottom: parent.bottom; topMargin: 16 }
            contentHeight: sections.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: sections
                width: parent.width
                spacing: 18

                Repeater {
                    model: root.columns

                    Column {
                        id: section
                        required property var modelData
                        required property int index
                        readonly property var items: root.board[modelData.key]
                        width: sections.width
                        spacing: 6

                        Item {
                            width: parent.width
                            height: 22
                            Rectangle { x: 4; width: 9; height: 9; radius: 5; anchors.verticalCenter: parent.verticalCenter; color: section.modelData.colour }
                            Label { x: 22; height: parent.height; text: `${section.modelData.name}  ${section.items.length || ""}`; font.weight: Font.Bold }
                            Label {
                                visible: section.modelData.key === "done" && section.items.length > 0
                                anchors { right: parent.right; rightMargin: 4 }
                                height: parent.height
                                text: "清空"
                                font.pixelSize: 11
                                color: Theme.dim
                                MouseArea { anchors { fill: parent; margins: -6 } onClicked: root.change(board => board.done = []) }
                            }
                        }
                        Repeater {
                            model: section.items
                            Rectangle {
                                id: card
                                required property string modelData
                                required property int index
                                width: section.width
                                height: Math.max(38, words.implicitHeight + 18)
                                radius: 12
                                color: over.hovered ? Theme.hover : Theme.card
                                HoverHandler { id: over }

                                function move(step: int): void {
                                    const from = section.modelData.key, to = root.columns[section.index + step].key, at = index;
                                    root.change(board => board[to].push(...board[from].splice(at, 1)));
                                }

                                Label {
                                    id: words
                                    x: 12
                                    width: parent.width - 24 - (over.hovered ? tools.width : 0)
                                    height: parent.height
                                    text: card.modelData
                                    wrapMode: Text.Wrap
                                    font.strikeout: section.modelData.key === "done"
                                    opacity: section.modelData.key === "done" ? 0.55 : 1
                                }
                                Row {
                                    id: tools
                                    visible: over.hovered
                                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                                    IconButton { visible: section.index > 0; width: 26; height: 26; symbol: "chevron_up"; size: 13; onClicked: card.move(-1) }
                                    IconButton { visible: section.index < 2; width: 26; height: 26; symbol: section.index ? "checkmark_alt" : "chevron_down"; size: 13; onClicked: card.move(1) }
                                    IconButton { width: 26; height: 26; symbol: "trash"; size: 13; onClicked: { const at = card.index; root.change(board => board[section.modelData.key].splice(at, 1)); } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
