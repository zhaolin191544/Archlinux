import QtQuick
import QtQuick.Layouts

Popup {
    id: root
    panelWidth: 360

    readonly property var data: Weather.forecast
    readonly property var now: data?.current ?? null
    readonly property bool day: now?.is_day === 1
    readonly property bool clear: (now?.weather_code ?? 0) <= 2
    readonly property var look: now ? Weather.describe(now.weather_code, day) : { symbol: "", text: "正在获取天气…" }
    readonly property real low: data ? Math.min(...data.daily.temperature_2m_min) : 0
    readonly property real high: data ? Math.max(...data.daily.temperature_2m_max) : 1
    onOpenChanged: if (open) Weather.refresh()

    // The sky covers the glass, so text on it is always white.
    tint: "transparent"
    Rectangle {
        parent: root.contentItem
        z: -1
        anchors.fill: parent
        radius: 20
        opacity: 0.86
        border { width: 1; color: "#33ffffff" }
        gradient: Gradient {
            GradientStop { position: 0; color: root.day ? (root.clear ? "#2f7fd6" : "#5b7188") : (root.clear ? "#0d1b3d" : "#232c3b") }
            GradientStop { position: 1; color: root.day ? (root.clear ? "#7db9ea" : "#8b9cab") : (root.clear ? "#354a7c" : "#465266") }
        }
    }

    component White: Label { color: "#ffffff" }
    component Card: Rectangle { width: parent.width; radius: 16; color: "#24ffffff" }

    function range(i: int): string { return data ? `最高 ${Math.round(data.daily.temperature_2m_max[i])}°  最低 ${Math.round(data.daily.temperature_2m_min[i])}°` : ""; }

    Column {
        width: parent.width
        spacing: 12

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 4
            Repeater {
                model: Weather.cities
                Rectangle {
                    required property var modelData
                    required property int index
                    width: cityName.implicitWidth + 24
                    height: 26
                    radius: 13
                    color: Weather.city === index ? "#40ffffff" : cityMouse.containsMouse ? "#1fffffff" : "transparent"
                    White { id: cityName; anchors.centerIn: parent; text: parent.modelData.name; font.weight: Font.Medium }
                    MouseArea { id: cityMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Weather.city = parent.index }
                }
            }
        }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14
                Symbol { height: temperature.height; text: root.look.symbol; size: 46; color: Weather.tint(root.look.symbol) }
                White { id: temperature; text: root.now ? `${Math.round(root.now.temperature_2m)}°` : "--"; font.pixelSize: 60; font.weight: Font.Light }
            }
            White { anchors.horizontalCenter: parent.horizontalCenter; text: root.look.text; font.pixelSize: 15; font.weight: Font.DemiBold }
            White { anchors.horizontalCenter: parent.horizontalCenter; topPadding: 4; text: root.range(0); font.pixelSize: 12; opacity: 0.85 }
        }

        Card {
            height: 96
            visible: root.data !== null
            ListView {
                anchors { fill: parent; margins: 10 }
                orientation: ListView.Horizontal
                clip: true
                model: root.data ? root.data.hourly.time.length : 0
                boundsBehavior: Flickable.StopAtBounds
                delegate: Column {
                    required property int index
                    readonly property var hourly: root.data.hourly
                    readonly property var sky: Weather.describe(hourly.weather_code[index], hourly.is_day[index] === 1)
                    width: 48
                    spacing: 8
                    White { anchors.horizontalCenter: parent.horizontalCenter; text: index ? `${Number(hourly.time[index].slice(11, 13))}时` : "现在"; font.pixelSize: 11; opacity: 0.85 }
                    Symbol { anchors.horizontalCenter: parent.horizontalCenter; height: 24; text: sky.symbol; size: 22; color: Weather.tint(sky.symbol) }
                    White { anchors.horizontalCenter: parent.horizontalCenter; text: `${Math.round(hourly.temperature_2m[index])}°`; font.weight: Font.DemiBold }
                }
                WheelHandler {
                    onWheel: event => {
                        const view = parent;
                        view.contentX = Math.max(0, Math.min(view.contentWidth - view.width, view.contentX - event.angleDelta.y - event.angleDelta.x));
                    }
                }
            }
        }

        Card {
            height: days.height + 16
            visible: root.data !== null
            Column {
                id: days
                x: 14
                y: 8
                width: parent.width - 28
                Repeater {
                    model: root.data ? root.data.daily.time.length : 0
                    Item {
                        id: row
                        required property int index
                        readonly property var daily: root.data.daily
                        readonly property var sky: Weather.describe(daily.weather_code[index], true)
                        readonly property real min: daily.temperature_2m_min[index]
                        readonly property real max: daily.temperature_2m_max[index]
                        readonly property int rain: daily.precipitation_probability_max[index] ?? 0
                        width: days.width
                        height: 32

                        Rectangle { visible: row.index > 0; width: parent.width; height: 1; color: "#1fffffff" }
                        White { height: parent.height; text: row.index ? "周" + "日一二三四五六"[new Date(row.daily.time[row.index] + "T00:00").getDay()] : "今天"; font.weight: Font.Medium }
                        Symbol { x: 48; width: 26; height: parent.height; text: row.sky.symbol; size: 20; color: Weather.tint(row.sky.symbol) }
                        White { x: 78; height: parent.height; visible: row.rain >= 20; text: `${row.rain}%`; font.pixelSize: 11; color: "#a5dcff" }
                        White { x: 112; width: 34; height: parent.height; horizontalAlignment: Text.AlignRight; text: `${Math.round(row.min)}°`; opacity: 0.7 }
                        Rectangle {
                            id: track
                            x: 156
                            width: parent.width - x - 44
                            height: 5
                            radius: 3
                            anchors.verticalCenter: parent.verticalCenter
                            color: "#33000000"
                            Rectangle {
                                readonly property real span: Math.max(1, root.high - root.low)
                                x: track.width * (row.min - root.low) / span
                                width: Math.max(6, track.width * (row.max - row.min) / span)
                                height: 5
                                radius: 3
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0; color: root.heat(row.min) }
                                    GradientStop { position: 1; color: root.heat(row.max) }
                                }
                            }
                        }
                        White { anchors.right: parent.right; height: parent.height; text: `${Math.round(row.max)}°`; font.weight: Font.Medium }
                    }
                }
            }
        }

        Row {
            width: parent.width
            spacing: 10
            visible: root.data !== null
            Repeater {
                model: root.now ? [["thermometer", "体感", `${Math.round(root.now.apparent_temperature)}°`], ["drop_fill", "湿度", `${root.now.relative_humidity_2m}%`], ["wind", "风速", `${Math.round(root.now.wind_speed_10m)} km/h`]] : []
                Rectangle {
                    required property var modelData
                    width: (parent.width - 20) / 3
                    height: 58
                    radius: 16
                    color: "#24ffffff"
                    Row {
                        x: 12; y: 9; spacing: 4
                        Symbol { height: 14; text: modelData[0]; size: 13; color: "#ffffff"; opacity: 0.75 }
                        White { height: 14; text: modelData[1]; font.pixelSize: 11; opacity: 0.75 }
                    }
                    White { x: 12; y: 29; text: modelData[2]; font.pixelSize: 15; font.weight: Font.DemiBold }
                }
            }
        }
    }

    function heat(t: real): color {
        return t < 0 ? "#6ab7ff" : t < 10 ? "#5fd0e6" : t < 18 ? "#8fd96f" : t < 26 ? "#ffd54a" : t < 32 ? "#ff9f3a" : "#ff5a45";
    }
}
