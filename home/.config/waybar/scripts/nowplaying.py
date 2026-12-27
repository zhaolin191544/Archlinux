#!/usr/bin/env python3
"""waybar 正在播放模块 — mac 风格：图标 + 曲名跑马灯 + LRC 同步歌词。

数据源：MPRIS（Spotify、Chrome/Brave/Firefox 里播的视频、mpv……都走这个协议）。
歌词源：lrclib.net（免费、无需 key），按 (艺人, 曲名, 时长) 查同步歌词，
       本地缓存在 ~/.cache/waybar-lyrics/，查不到就退回曲名跑马灯。

输出：waybar custom 模块的 JSON 流（return-type: json + exec 常驻）。
  text    正在播放的歌词行（♪ 前缀）或「曲名 · 艺人」跑马灯
  alt     播放器名（spotify/chrome/…）→ 配置里 format-icons 换图标
  class   [播放状态, 播放器名, "lyric"?] → CSS 上色
  tooltip 完整曲目信息 + 歌词上下文

子命令（waybar 的点击/滚轮绑定用）：
  nowplaying.py toggle | next | prev   — 作用于当前显示的那个播放器
"""

import json
import os
import re
import subprocess
import sys
import threading
import urllib.parse
import urllib.request

import gi

gi.require_version("Playerctl", "2.0")
from gi.repository import GLib, Playerctl  # noqa: E402

CACHE_DIR = os.path.expanduser("~/.cache/waybar-lyrics")
STATE_FILE = os.path.expanduser("~/.cache/waybar-nowplaying-player")
WIDTH = 22          # 显示窗口字符数，超出走跑马灯（菜单栏要短）
TICK_PLAYING = 500  # ms，播放中的刷新节拍（歌词/跑马灯都靠它）
TICK_IDLE = 2000

# ─── 子命令：点击控制 ─────────────────────────────────────────────────────


def control(cmd):
    try:
        with open(STATE_FILE) as f:
            player = f.read().strip()
    except OSError:
        player = ""
    args = ["playerctl"] + (["-p", player] if player else [])
    action = {"toggle": "play-pause", "next": "next", "prev": "previous"}[cmd]
    subprocess.run(args + [action], check=False)


# ─── 歌词 ─────────────────────────────────────────────────────────────────

LRC_TS = re.compile(r"\[(\d+):(\d+(?:\.\d+)?)\]")


def parse_lrc(text):
    lines = []
    for raw in text.splitlines():
        stamps = LRC_TS.findall(raw)
        if not stamps:
            continue
        lyric = LRC_TS.sub("", raw).strip()
        for m, s in stamps:
            lines.append((int(m) * 60 + float(s), lyric))
    lines.sort(key=lambda x: x[0])
    return lines


class Lyrics:
    """异步取歌词 + 磁盘缓存。get() 永不阻塞。"""

    def __init__(self):
        self.cache = {}      # key -> list[(sec, line)] | None(查过没有) | "pending"
        os.makedirs(CACHE_DIR, exist_ok=True)

    @staticmethod
    def _key(artist, title):
        raw = f"{artist}\x00{title}".lower()
        return re.sub(r"[^\w一-鿿-]", "_", raw)[:120]

    def get(self, artist, title, duration_s):
        if not artist or not title:
            return None
        key = self._key(artist, title)
        if key in self.cache:
            v = self.cache[key]
            return v if isinstance(v, list) else None
        path = os.path.join(CACHE_DIR, key + ".json")
        if os.path.exists(path):
            try:
                with open(path) as f:
                    data = json.load(f)
                self.cache[key] = [tuple(x) for x in data] if data else None
            except (OSError, ValueError):
                self.cache[key] = None
            return self.get(artist, title, duration_s)
        self.cache[key] = "pending"
        threading.Thread(
            target=self._fetch, args=(key, path, artist, title, duration_s), daemon=True
        ).start()
        return None

    def _fetch(self, key, path, artist, title, duration_s):
        synced = None
        try:
            q = urllib.parse.urlencode(
                {"artist_name": artist, "track_name": title}
                | ({"duration": int(duration_s)} if duration_s else {})
            )
            req = urllib.request.Request(
                f"https://lrclib.net/api/get?{q}",
                headers={"User-Agent": "waybar-nowplaying (personal use)"},
            )
            with urllib.request.urlopen(req, timeout=10) as r:
                synced = json.load(r).get("syncedLyrics")
        except Exception:
            pass
        if not synced:  # 精确匹配失败 → 搜索取第一个带同步歌词的结果
            try:
                q = urllib.parse.urlencode({"artist_name": artist, "track_name": title})
                req = urllib.request.Request(
                    f"https://lrclib.net/api/search?{q}",
                    headers={"User-Agent": "waybar-nowplaying (personal use)"},
                )
                with urllib.request.urlopen(req, timeout=10) as r:
                    for hit in json.load(r):
                        if hit.get("syncedLyrics"):
                            synced = hit["syncedLyrics"]
                            break
            except Exception:
                pass
        lines = parse_lrc(synced) if synced else []
        result = lines if lines else None
        self.cache[key] = result
        try:
            with open(path, "w") as f:
                json.dump(result or [], f, ensure_ascii=False)
        except OSError:
            pass


# ─── 播放器选择 ───────────────────────────────────────────────────────────


def player_rank(name, status):
    playing = 0 if status == "Playing" else 1
    prefer = 0 if name.startswith("spotify") else 1
    return (playing, prefer)


def pick_player():
    best, best_rank = None, None
    for pn in Playerctl.list_players():
        try:
            p = Playerctl.Player.new_from_name(pn)
            status = p.props.status or "Stopped"
            if status == "Stopped" and not p.get_title():
                continue
            rank = player_rank(pn.name, status)
            if best_rank is None or rank < best_rank:
                best, best_rank = p, rank
        except GLib.Error:
            continue
    return best


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


# ─── 标题回退：流媒体站点经常不填 MediaSession 元数据 ─────────────────────
#
# Netflix 这类站的 MPRIS title 只有站名（"Netflix"），看不出在放什么。
# 回退方案：问 niri 要浏览器窗口标题（标签页标题），剥掉浏览器后缀。
# 标签页标题也只有站名时就没辙了 —— 那是站方不给，谁也拿不到。

GENERIC_TITLES = {
    "netflix", "youtube", "bilibili", "prime video", "disney+", "hbo max",
    "max", "hulu", "spotify", "twitch",
}
BROWSER_APPIDS = {
    "chrome": ("google-chrome", "chrome", "chromium"),
    "chromium": ("chromium", "google-chrome"),
    "brave": ("brave",),
    "firefox": ("firefox", "zen"),
    "edge": ("edge",),
}
_BROWSER_SUFFIX = re.compile(
    r"\s+[-—–]\s+(Google Chrome|Chromium|Brave|Mozilla Firefox|Firefox|"
    r"Microsoft.? Edge|Zen Browser)$"
)
_win_title_cache = {"ts": 0.0, "val": None}


def is_generic_title(title):
    t = (title or "").strip().lower()
    return not t or t in GENERIC_TITLES


def browser_window_title(player_name):
    """从 niri 窗口标题猜正在看的内容；拿不到返回 None。带 2s 缓存。"""
    import time as _t

    if _t.time() - _win_title_cache["ts"] < 2:
        return _win_title_cache["val"]
    val = None
    try:
        wins = json.loads(
            subprocess.run(
                ["niri", "msg", "-j", "windows"],
                capture_output=True, text=True, timeout=2,
            ).stdout
        )
        ids = BROWSER_APPIDS.get(player_name, (player_name,))
        for w in wins:
            app = (w.get("app_id") or "").lower()
            if not any(i in app for i in ids):
                continue
            t = _BROWSER_SUFFIX.sub("", (w.get("title") or "").strip())
            # 剥掉 "Netflix" / "看《xx》| Netflix..." 一类站名装饰
            t = re.sub(r"\s*[|·-]\s*Netflix.*$", "", t, flags=re.I)
            t = re.sub(r"^(观看|Watch)\s*", "", t, flags=re.I)
            if t and t.lower() not in GENERIC_TITLES:
                val = t
                break
    except Exception:
        pass
    _win_title_cache["ts"] = _t.time()
    _win_title_cache["val"] = val
    return val


# ─── 主循环 ───────────────────────────────────────────────────────────────


class NowPlaying:
    def __init__(self):
        self.lyrics = Lyrics()
        self.last_out = None
        self.last_track = None
        self.scroll = 0
        self.schedule(TICK_IDLE)
        GLib.MainLoop().run()

    def schedule(self, ms):
        GLib.timeout_add(ms, self.tick)

    def emit(self, obj):
        out = json.dumps(obj, ensure_ascii=False)
        if out != self.last_out:
            print(out, flush=True)
            self.last_out = out

    def tick(self):
        try:
            self.render()
        except Exception:
            self.emit({"text": ""})
            self.schedule(TICK_IDLE)  # 出错也要把节拍接上，否则循环就断了
        return False  # 每次单发，按状态重排节拍

    def render(self):
        p = pick_player()
        if p is None:
            self.emit({"text": ""})
            self.schedule(TICK_IDLE)
            return

        name = (p.props.player_name or "player").split(".")[0].lower()
        status = p.props.status or "Stopped"
        title = p.get_title() or ""
        artist = p.get_artist() or ""
        # Netflix 等站 MPRIS 只给站名 → 用浏览器标签页标题兜底
        if is_generic_title(title) or title.strip().lower() == name:
            fallback = browser_window_title(name)
            if fallback:
                title = fallback
        album = p.get_album() or ""
        meta = p.props.metadata
        length_us = 0
        if meta and "mpris:length" in meta.keys():
            length_us = meta["mpris:length"]
        try:
            pos_s = (p.get_position() or 0) / 1e6
        except GLib.Error:
            pos_s = 0

        try:
            with open(STATE_FILE, "w") as f:
                f.write(p.props.player_name or "")
        except OSError:
            pass

        track_key = (name, title, artist)
        if track_key != self.last_track:
            self.last_track = track_key
            self.scroll = 0

        lines = self.lyrics.get(artist, title, length_us / 1e6)
        current = nxt = None
        if lines and status == "Playing" and pos_s > 0:
            for i, (t, line) in enumerate(lines):
                if pos_s >= t:
                    if line:
                        current = line
                        nxt = next((l for t2, l in lines[i + 1:] if l), None)
                else:
                    break

        base = f"{title} · {artist}" if artist else title
        if current:
            text, is_lyric = f"♪ {current}", True
        else:
            text, is_lyric = base, False

        # 跑马灯：超宽时循环滚动（mac Dock 悬停标题的感觉）
        if len(text) > WIDTH:
            loop = text + "   ⋯   "
            i = self.scroll % len(loop)
            text = (loop + loop)[i : i + WIDTH]
            if status == "Playing":
                self.scroll += 1
        else:
            self.scroll = 0

        classes = [status.lower(), name] + (["lyric"] if is_lyric else [])
        tip = [f"<b>{esc(title)}</b>"]
        if artist:
            tip.append(f"{esc(artist)}{' · ' + esc(album) if album else ''}")
        state_zh = {"Playing": "播放中", "Paused": "已暂停", "Stopped": "已停止"}[status]
        pos_str = f"{int(pos_s // 60)}:{int(pos_s % 60):02d}"
        len_str = (
            f"{int(length_us / 1e6 // 60)}:{int(length_us / 1e6 % 60):02d}"
            if length_us
            else "--"
        )
        tip.append(f"{name} · {state_zh} · {pos_str} / {len_str}")
        if current:
            tip.append("")
            tip.append(f"<i>{esc(current)}</i>")
            if nxt:
                tip.append(f'<span alpha="55%">{esc(nxt)}</span>')
        tip.append("")
        tip.append('<span alpha="55%">点击=暂停/播放 · 滚轮=切歌</span>')

        self.emit(
            {
                "text": esc(text),
                "alt": name,
                "class": classes,
                "tooltip": "\n".join(tip),
            }
        )
        self.schedule(TICK_PLAYING if status == "Playing" else TICK_IDLE)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        control(sys.argv[1])
    else:
        NowPlaying()
