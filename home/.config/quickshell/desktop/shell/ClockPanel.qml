import QtQuick
import Quickshell
import Quickshell.Io

Popup {
    id: root
    panelWidth: 340

    property int offset: 0
    readonly property date today: clock.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    // Monday first.
    readonly property int lead: (month.getDay() + 6) % 7
    readonly property var lunarMonths: lunarFile.loaded ? JSON.parse(lunarFile.text()) : []
    property date selected: today
    onOpenChanged: {
        Notifications.listShown = open;
        if (open) {
            offset = 0;
            selected = today;
        }
    }

    readonly property var solarFestivals: ({ "1-1": "元旦", "2-14": "情人节", "3-8": "妇女节", "5-1": "劳动节", "5-4": "青年节", "6-1": "儿童节", "10-1": "国庆节", "12-24": "平安夜", "12-25": "圣诞节" })
    readonly property var lunarFestivals: ({ "正月初一": "春节", "正月十五": "元宵节", "五月初五": "端午节", "七月初七": "七夕", "八月十五": "中秋节", "九月初九": "重阳节", "腊月初八": "腊八节" })

    function iso(d: date): string { return Qt.formatDate(d, "yyyy-MM-dd"); }
    function sameDay(a: date, b: date): bool { return iso(a) === iso(b); }
    // The table lists the first day of every lunar month.
    function lunar(d: date): var {
        const key = iso(d);
        let start = null;
        for (const entry of lunarMonths) {
            if (entry[0] > key)
                break;
            start = entry;
        }
        if (!start)
            return { month: "", day: "", first: false };
        const [y, m, dd] = start[0].split("-").map(Number);
        const n = Math.round((Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) - Date.UTC(y, m - 1, dd)) / 864e5) + 1;
        const digits = "十一二三四五六七八九";
        const day = n === 10 ? "初十" : n === 20 ? "二十" : n === 30 ? "三十" : ["初", "十", "廿"][Math.floor(n / 10)] + digits[n % 10];
        return { month: start[1], day, first: n === 1 };
    }
    function festival(d: date): string {
        const l = lunar(d);
        const tomorrow = lunar(new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1));
        return lunarFestivals[l.month + l.day] ?? (tomorrow.month === "正月" && tomorrow.first ? "除夕" : solarFestivals[`${d.getMonth() + 1}-${d.getDate()}`] ?? "");
    }

    SystemClock { id: clock; precision: root.open ? SystemClock.Seconds : SystemClock.Minutes }
    FileView { id: lunarFile; path: Quickshell.shellPath("lunar.json") }

    Column {
        width: parent.width
        spacing: 14

        Item {
            width: parent.width
            height: 62
            Label {
                id: time
                text: Qt.formatTime(root.today, "HH:mm")
                font.pixelSize: 48
                font.weight: Font.Light
                font.features: { "tnum": 1 }
            }
            Label {
                anchors { left: time.right; leftMargin: 6; baseline: time.baseline }
                text: Qt.formatTime(root.today, "ss")
                font.pixelSize: 17
                color: Theme.dim
            }
            Column {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4
                Label { anchors.right: parent.right; text: "星期" + "日一二三四五六"[root.selected.getDay()]; font.weight: Font.DemiBold; color: Theme.red }
                Label { anchors.right: parent.right; text: { const l = root.lunar(root.selected); return l.month + l.day; } font.pixelSize: 12; color: Theme.dim }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        Item {
            width: parent.width
            height: 28
            Label { x: 6; height: parent.height; text: Qt.formatDate(root.month, "yyyy年M月"); font.pixelSize: 15; font.weight: Font.Bold }
            Row {
                anchors.right: parent.right
                height: parent.height
                IconButton { width: 28; height: 28; symbol: "chevron_left"; size: 14; onClicked: root.offset-- }
                IconButton { width: 28; height: 28; symbol: "circle_fill"; size: 7; onClicked: { root.offset = 0; root.selected = root.today; } }
                IconButton { width: 28; height: 28; symbol: "chevron_right"; size: 14; onClicked: root.offset++ }
            }
        }
        Grid {
            id: grid
            columns: 7
            width: parent.width
            rowSpacing: 2
            readonly property real cell: width / 7

            Repeater {
                model: ["一", "二", "三", "四", "五", "六", "日"]
                Label { required property string modelData; required property int index; width: grid.cell; height: 22; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 11; color: Theme.dim }
            }
            Repeater {
                model: 42
                Item {
                    id: cell
                    required property int index
                    readonly property date day: new Date(root.month.getFullYear(), root.month.getMonth(), 1 - root.lead + index)
                    readonly property bool now: root.sameDay(day, root.today)
                    readonly property bool inMonth: day.getMonth() === root.month.getMonth()
                    readonly property string feast: root.festival(day)
                    readonly property var moon: root.lunar(day)

                    width: grid.cell
                    height: 40
                    opacity: inMonth ? 1 : 0.32

                    Rectangle {
                        anchors.centerIn: parent
                        width: 38
                        height: 38
                        radius: 19
                        color: cell.now ? Theme.red : dayMouse.containsMouse ? Theme.hover : "transparent"
                        border { width: root.sameDay(cell.day, root.selected) && !cell.now ? 1 : 0; color: Theme.dim }
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 4
                        text: cell.day.getDate()
                        font.pixelSize: 15
                        font.weight: cell.now ? Font.Bold : Font.Medium
                        color: cell.now ? "#ffffff" : cell.day.getDay() % 6 ? Theme.text : Theme.dim
                    }
                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 22
                        text: cell.feast || (cell.moon.first ? cell.moon.month : cell.moon.day)
                        font.pixelSize: 9
                        color: cell.now ? "#ffffff" : cell.feast ? Theme.red : Theme.dim
                    }
                    MouseArea { id: dayMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.selected = cell.day }
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        Item {
            width: parent.width
            height: 24
            Label { x: 6; height: parent.height; text: Notifications.list.length ? "通知" : "没有新通知"; font.weight: Font.Bold; color: Notifications.list.length ? Theme.text : Theme.dim }
            Rectangle {
                visible: Notifications.list.length > 0
                anchors.right: parent.right
                width: clearText.implicitWidth + 20
                height: 24
                radius: 12
                color: clearMouse.containsMouse ? Theme.hover : Theme.card
                Label { id: clearText; anchors.centerIn: parent; text: "全部清除"; font.pixelSize: 11 }
                MouseArea { id: clearMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Notifications.clear() }
            }
        }
        ListView {
            width: parent.width
            height: Math.min(contentHeight, 420)
            visible: count > 0
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            model: Notifications.list
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: entry.implicitHeight
                radius: 16
                color: entry.hovered ? Theme.hover : Theme.card
                NotificationCard { id: entry; anchors.fill: parent; item: parent.modelData; now: root.today }
            }
        }
    }
}
