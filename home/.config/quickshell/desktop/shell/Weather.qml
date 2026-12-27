pragma Singleton
// Forecasts from open-meteo for the cities in the existing location file.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int city: 0
    readonly property var cities: places.loaded ? JSON.parse(places.text()).cities ?? [] : []
    property var forecasts: ({})
    readonly property var forecast: forecasts[cities[city]?.name] ?? null
    readonly property var home: forecasts[cities[0]?.name] ?? null

    // [day symbol, night symbol, text]
    function describe(code: int, day: bool): var {
        const [sun, moon, text] = code <= 1 ? ["sun_max_fill", "moon_stars_fill", "晴"]
            : code === 2 ? ["cloud_sun_fill", "cloud_moon_fill", "多云"]
            : code === 3 ? ["cloud_fill", "cloud_fill", "阴"]
            : code <= 48 ? ["cloud_fog_fill", "cloud_fog_fill", "雾"]
            : code <= 55 ? ["cloud_drizzle_fill", "cloud_drizzle_fill", "毛毛雨"]
            : code <= 57 ? ["cloud_sleet_fill", "cloud_sleet_fill", "冻雨"]
            : code <= 65 ? ["cloud_rain_fill", "cloud_rain_fill", code === 61 ? "小雨" : code === 63 ? "中雨" : "大雨"]
            : code <= 67 ? ["cloud_sleet_fill", "cloud_sleet_fill", "冻雨"]
            : code <= 77 ? ["cloud_snow_fill", "cloud_snow_fill", code === 75 ? "大雪" : code === 73 ? "中雪" : "小雪"]
            : code <= 82 ? ["cloud_heavyrain_fill", "cloud_heavyrain_fill", "阵雨"]
            : code <= 86 ? ["cloud_snow_fill", "cloud_snow_fill", "阵雪"]
            : ["cloud_bolt_rain_fill", "cloud_bolt_rain_fill", "雷阵雨"];
        return { symbol: day ? sun : moon, text };
    }
    function tint(symbol: string): color {
        return symbol.startsWith("sun") ? "#ffd60a" : symbol.startsWith("moon") ? "#ffe9a8" : "#ffffff";
    }

    function refresh(): void {
        for (const place of cities)
            load(place);
    }
    function load(place: var): void {
        const request = new XMLHttpRequest();
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            if (request.status !== 200) {
                timer.interval = 60000;
                return;
            }
            const next = Object.assign({}, root.forecasts);
            next[place.name] = JSON.parse(request.responseText);
            root.forecasts = next;
        };
        request.open("GET", `https://api.open-meteo.com/v1/forecast?latitude=${place.lat}&longitude=${place.lon}`
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day"
            + "&hourly=temperature_2m,weather_code,is_day&forecast_hours=24"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset"
            + "&timezone=auto&forecast_days=7");
        request.send();
    }

    onCitiesChanged: refresh()

    FileView {
        id: places
        path: `${Quickshell.env("HOME")}/.config/waybar/scripts/weather-location.json`
        watchChanges: true
        onFileChanged: reload()
    }
    Timer {
        id: timer
        interval: 900000
        running: true
        repeat: true
        onTriggered: {
            interval = 900000;
            root.refresh();
        }
    }
}
