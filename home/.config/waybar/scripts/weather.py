#!/usr/bin/env python3
"""waybar 天气模块 — open-meteo（免费无 key）+ IP 定位。

一次性执行（waybar interval 轮询）。输出一行 JSON：
  text    图标 + 当前气温
  tooltip 城市、天况、体感/湿度/风 + 未来几天预报
  class   "weather"（正常）/ "stale"（网络失败、显示的是缓存）

定位结果和最近一次成功数据都落盘缓存：断网时继续显示旧数据并标注（缓存）。
"""

import json
import os
import time
import urllib.parse
import urllib.request

LOC_CACHE = os.path.expanduser("~/.cache/waybar-weather-loc.json")
DATA_CACHE = os.path.expanduser("~/.cache/waybar-weather-last.json")

# WMO weather code → (Nerd Font 图标, 中文)
WMO = {
    0: ("󰖙", "晴"),
    1: ("󰖙", "基本晴"),
    2: ("󰖕", "多云"),
    3: ("󰖐", "阴"),
    45: ("󰖑", "雾"),
    48: ("󰖑", "雾凇"),
    51: ("󰖗", "毛毛雨"),
    53: ("󰖗", "毛毛雨"),
    55: ("󰖗", "毛毛雨"),
    56: ("󰙿", "冻雨"),
    57: ("󰙿", "冻雨"),
    61: ("󰖗", "小雨"),
    63: ("󰖖", "中雨"),
    65: ("󰖖", "大雨"),
    66: ("󰙿", "冻雨"),
    67: ("󰙿", "冻雨"),
    71: ("󰖘", "小雪"),
    73: ("󰖘", "中雪"),
    75: ("󰼶", "大雪"),
    77: ("󰖘", "雪粒"),
    80: ("󰖗", "阵雨"),
    81: ("󰖖", "阵雨"),
    82: ("󰖖", "强阵雨"),
    85: ("󰖘", "阵雪"),
    86: ("󰼶", "强阵雪"),
    95: ("󰖓", "雷阵雨"),
    96: ("󰖓", "雷阵雨伴冰雹"),
    99: ("󰖓", "雷阵雨伴冰雹"),
}
WEEKDAY = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]


def fetch_json(url, timeout=10):
    req = urllib.request.Request(url, headers={"User-Agent": "waybar-weather"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.load(r)


MANUAL_LOC = os.path.expanduser("~/.config/waybar/scripts/weather-location.json")


def locate_cn():
    """国内 IP 库定位。挂代理时国外 API 只能看到代理出口（比如 Ashburn），
    而 clash 规则对国内域名走直连 —— pconline 看到的才是真实出口 IP。
    它只给城市名，再用 open-meteo 地理编码换成坐标。"""
    req = urllib.request.Request(
        "http://whois.pconline.com.cn/ipJson.jsp?json=true",
        headers={"User-Agent": "waybar-weather"},
    )
    with urllib.request.urlopen(req, timeout=8) as r:
        d = json.loads(r.read().decode("gbk"))
    city = (d.get("city") or d.get("pro") or "").removesuffix("市").removesuffix("省")
    if not city:
        raise RuntimeError("no city")
    q = urllib.parse.urlencode({"name": city, "count": 1, "language": "zh"})
    g = fetch_json(f"https://geocoding-api.open-meteo.com/v1/search?{q}")
    hit = g["results"][0]
    return {"lat": hit["latitude"], "lon": hit["longitude"], "city": city}


def get_location():
    # 手动指定优先：~/.config/waybar/scripts/weather-location.json
    # 新格式 {"cities": [{"name","lat","lon"}, ...]} — pill 显示第一个城市，
    # 其余城市在下拉卡片（glass-panel weather）里切换查看。
    try:
        with open(MANUAL_LOC) as f:
            loc = json.load(f)
        if "cities" in loc and loc["cities"]:
            c = loc["cities"][0]
            return {"lat": c["lat"], "lon": c["lon"], "city": c.get("name", "")}
        if "lat" in loc and "lon" in loc:
            return loc
    except (OSError, ValueError):
        pass
    # 缓存 24h：IP 定位不需要频繁做
    try:
        with open(LOC_CACHE) as f:
            loc = json.load(f)
        if time.time() - loc.get("ts", 0) < 86400:
            return loc
    except (OSError, ValueError):
        pass
    loc = None
    for probe in (
        locate_cn,
        lambda: (lambda d: {
            "lat": float(d["loc"].split(",")[0]),
            "lon": float(d["loc"].split(",")[1]),
            "city": d.get("city", ""),
        })(fetch_json("https://ipinfo.io/json")),
        lambda: (lambda d: {"lat": d["lat"], "lon": d["lon"], "city": d.get("city", "")})(
            fetch_json("http://ip-api.com/json/?fields=lat,lon,city")
        ),
    ):
        try:
            loc = probe()
            break
        except Exception:
            continue
    if loc is None:
        return None
    loc["ts"] = time.time()
    try:
        with open(LOC_CACHE, "w") as f:
            json.dump(loc, f)
    except OSError:
        pass
    return loc


def build(loc):
    q = urllib.parse.urlencode(
        {
            "latitude": loc["lat"],
            "longitude": loc["lon"],
            "current": "temperature_2m,apparent_temperature,relative_humidity_2m,"
            "weather_code,wind_speed_10m",
            "daily": "weather_code,temperature_2m_max,temperature_2m_min,"
            "precipitation_probability_max",
            "timezone": "auto",
            "forecast_days": 4,
        }
    )
    d = fetch_json(f"https://api.open-meteo.com/v1/forecast?{q}")
    cur = d["current"]
    icon, desc = WMO.get(cur["weather_code"], ("󰖕", "未知"))
    text = f"{icon} {round(cur['temperature_2m'])}°"

    tip = [f"<b>{loc.get('city') or '当前位置'}</b> · {desc}"]
    tip.append(
        f"体感 {round(cur['apparent_temperature'])}° · "
        f"湿度 {cur['relative_humidity_2m']}% · "
        f"风 {round(cur['wind_speed_10m'])} km/h"
    )
    tip.append("")
    daily = d["daily"]
    for i, date in enumerate(daily["time"]):
        di, dd = WMO.get(daily["weather_code"][i], ("󰖕", ""))
        day = (
            "今天"
            if i == 0
            else "明天"
            if i == 1
            else WEEKDAY[time.strptime(date, "%Y-%m-%d").tm_wday]
        )
        rain = daily["precipitation_probability_max"][i]
        rain_s = f" · 降水 {rain}%" if rain and rain >= 20 else ""
        tip.append(
            f"{day}  {di} {dd}  "
            f"{round(daily['temperature_2m_min'][i])}~{round(daily['temperature_2m_max'][i])}°"
            f"{rain_s}"
        )
    return {"text": text, "tooltip": "\n".join(tip), "class": "weather"}


def main():
    try:
        loc = get_location()
        if loc is None:
            raise RuntimeError("no location")
        out = build(loc)
        with open(DATA_CACHE, "w") as f:
            json.dump({"ts": time.time(), "out": out}, f, ensure_ascii=False)
    except Exception:
        # 网络失败 → 6 小时内用缓存顶着，并标注；再久就隐藏模块
        try:
            with open(DATA_CACHE) as f:
                c = json.load(f)
            if time.time() - c["ts"] < 6 * 3600:
                out = c["out"]
                out["class"] = "stale"
                out["tooltip"] += "\n\n<i>（网络不通，显示缓存数据）</i>"
            else:
                out = {"text": ""}
        except (OSError, ValueError):
            out = {"text": ""}
    print(json.dumps(out, ensure_ascii=False))


if __name__ == "__main__":
    main()
