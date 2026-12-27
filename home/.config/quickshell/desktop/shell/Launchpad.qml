// Every program, in pages over the blurred wallpaper. The Dock stays above it.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    property bool open: false
    signal dismissed

    readonly property int columns: 7
    readonly property int rows: 5
    readonly property int pageSize: columns * rows
    readonly property var apps: Apps.search(field.text)
    property int selected: -1
    onAppsChanged: { selected = field.text ? 0 : -1; pages.currentIndex = 0; }

    property real progress: 0
    Behavior on progress { NumberAnimation { duration: Theme.panel; easing.type: Easing.OutCubic } }
    onBackingWindowVisibleChanged: if (backingWindowVisible) progress = Qt.binding(() => root.open ? 1 : 0)

    visible: open || progress > 0
    onOpenChanged: if (open) {
        field.clear();
        selected = -1;
        pages.currentIndex = 0;
        pages.positionViewAtBeginning();
        field.forceActiveFocus();
    }

    function launch(app: var): void {
        dismissed();
        Apps.launch(app);
    }
    function select(index: int): void {
        selected = Math.max(0, Math.min(apps.length - 1, index));
        pages.currentIndex = Math.floor(selected / pageSize);
    }
    function turn(step: int): void {
        selected = -1;
        pages.currentIndex = Math.max(0, Math.min(pages.count - 1, pages.currentIndex + step));
    }

    WlrLayershell.namespace: "shell-launchpad"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.dark ? "#59000000" : "#59ffffff"

    MouseArea {
        anchors.fill: parent
        onClicked: root.dismissed()
        property real travel: 0
        onWheel: event => {
            travel += event.angleDelta.y || event.angleDelta.x;
            if (Math.abs(travel) < 120)
                return;
            root.turn(travel > 0 ? -1 : 1);
            travel = 0;
        }
    }

    Item {
        anchors.fill: parent
        opacity: root.progress
        scale: 1.06 - 0.06 * root.progress

        Rectangle {
            id: box
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.06)
            width: 300
            height: 36
            radius: 12
            color: Theme.card
            border { width: 1; color: Theme.line }

            MouseArea { anchors.fill: parent; onClicked: field.forceActiveFocus() }
            Symbol { x: 10; width: 20; height: parent.height; text: "search"; size: 16; color: Theme.dim }
            TextInput {
                id: field
                x: 38
                width: parent.width - 50
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                font { family: Theme.font; pixelSize: 15 }
                color: Theme.text
                selectionColor: Theme.accent
                clip: true
                focus: true

                Keys.onEscapePressed: text ? clear() : root.dismissed()
                Keys.onPressed: event => {
                    const step = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -root.columns, [Qt.Key_Down]: root.columns }[event.key];
                    if (step)
                        root.select(root.selected < 0 ? pages.currentIndex * root.pageSize : root.selected + step);
                    else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown)
                        root.turn(event.key === Qt.Key_PageUp ? -1 : 1);
                    else
                        return;
                    event.accepted = true;
                }
                onAccepted: if (root.apps[root.selected]) root.launch(root.apps[root.selected])

                Label { visible: !field.text && !field.preeditText; height: parent.height; text: "搜索"; font.pixelSize: 15; color: Theme.dim }
            }
        }

        Label {
            visible: root.apps.length === 0
            anchors.centerIn: parent
            text: "没有匹配的应用"
            font.pixelSize: 17
            color: Theme.dim
        }

        ListView {
            id: pages
            anchors { left: parent.left; right: parent.right; top: box.bottom; bottom: dots.top; topMargin: 24; bottomMargin: 12 }
            orientation: ListView.Horizontal
            snapMode: ListView.SnapOneItem
            highlightRangeMode: ListView.StrictlyEnforceRange
            highlightMoveDuration: 320
            interactive: false
            // Keep every page alive so that turning never waits for icons.
            cacheBuffer: width * 8
            model: Math.ceil(root.apps.length / root.pageSize)

            delegate: Item {
                id: page
                required property int index
                width: pages.width
                height: pages.height

                Grid {
                    id: grid
                    anchors.centerIn: parent
                    columns: root.columns
                    readonly property real cellWidth: Math.min(190, page.width * 0.86 / root.columns)
                    readonly property real cellHeight: Math.min(190, page.height / root.rows)
                    width: cellWidth * root.columns
                    height: cellHeight * root.rows

                    Repeater {
                        model: root.apps.slice(page.index * root.pageSize, (page.index + 1) * root.pageSize)

                        Item {
                            id: tile
                            required property var modelData
                            required property int index
                            readonly property bool current: page.index * root.pageSize + index === root.selected
                            readonly property string picture: Apps.icon(modelData.id, modelData.icon)
                            width: grid.cellWidth
                            height: grid.cellHeight

                            Rectangle {
                                anchors.centerIn: parent
                                width: 132
                                height: Math.min(148, parent.height - 4)
                                radius: 20
                                color: tile.current || area.containsMouse ? Theme.hover : "transparent"
                                Behavior on color { ColorAnimation { duration: Theme.quick } }

                                Item {
                                    id: art
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    y: 10
                                    width: Math.min(92, parent.height - 46)
                                    height: width
                                    scale: area.pressed ? 0.92 : 1
                                    Behavior on scale { NumberAnimation { duration: Theme.quick } }
                                    Image {
                                        anchors { fill: parent; margins: tile.picture.includes("/icons/dock/") ? 0 : parent.width * 0.07 }
                                        source: tile.picture
                                        sourceSize: Qt.size(256, 256)
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        mipmap: true
                                    }
                                }
                                Label {
                                    anchors { top: art.bottom; topMargin: 6; horizontalCenter: parent.horizontalCenter }
                                    width: Math.min(implicitWidth, 120)
                                    text: tile.modelData.name
                                    font.weight: Font.Medium
                                }
                                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: root.launch(tile.modelData) }
                            }
                        }
                    }
                }
            }
        }

        Row {
            id: dots
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 104 }
            height: 16
            opacity: pages.count > 1 ? 1 : 0
            Repeater {
                model: pages.count
                Item {
                    id: dot
                    required property int index
                    width: 20
                    height: 16
                    Rectangle { anchors.centerIn: parent; width: 8; height: 8; radius: 4; color: Theme.text; opacity: dot.index === pages.currentIndex ? 0.95 : 0.35 }
                    MouseArea { anchors.fill: parent; onClicked: root.turn(dot.index - pages.currentIndex) }
                }
            }
        }
    }
}
