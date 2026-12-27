#!/usr/bin/env python3
"""macOS-style menu-bar app name. Streams JSON for a waybar custom module."""
import json
import subprocess
import sys

# Frontmost-app label, matching how macOS writes it in the menu bar.
NAMES = {
    "kitty": "终端",
    "Alacritty": "终端",
    "org.gnome.Terminal": "终端",
    "google-chrome": "Google Chrome",
    "Google-chrome": "Google Chrome",
    "chromium": "Chromium",
    "brave-browser": "Brave",
    "Brave-browser": "Brave",
    "firefox": "Firefox",
    "org.telegram.desktop": "Telegram",
    "TelegramDesktop": "Telegram",
    "wechat": "微信",
    "weixin": "微信",
    "dev.zed.Zed": "Zed",
    "zed": "Zed",
    "obsidian": "Obsidian",
    "md.obsidian.Obsidian": "Obsidian",
    "typora": "Typora",
    "spotify": "Spotify",
    "code": "Code",
    "Code": "Code",
    "org.gnome.Nautilus": "访达",
    "nautilus": "访达",
    "org.gnome.Settings": "系统设置",
    "gnome-control-center": "系统设置",
    "org.gnome.Software": "App Store",
    "org.mozilla.firefox": "Firefox",
    "mpv": "mpv",
    "org.pulseaudio.pavucontrol": "声音",
    "pavucontrol": "声音",
    "io.missioncenter.MissionCenter": "活动监视器",
    "org.gnome.Calculator": "计算器",
    "org.gnome.TextEditor": "文本编辑",
    "org.gnome.Loupe": "预览",
    "com.obsproject.Studio": "OBS Studio",
    "steam": "Steam",
    "steam_app": "Steam",
}


def friendly(app_id: str | None) -> str:
    if not app_id:
        return "桌面"
    if app_id in NAMES:
        return NAMES[app_id]
    low = app_id.lower()
    for key, label in NAMES.items():
        if key.lower() == low or key.lower() in low:
            return label
    tail = app_id.split(".")[-1]
    tail = tail.replace("-", " ").replace("_", " ")
    return tail[:1].upper() + tail[1:] if tail else "桌面"


def emit(app_id: str | None) -> None:
    label = friendly(app_id)
    sys.stdout.write(json.dumps({"text": label, "class": "appname", "tooltip": label}) + "\n")
    sys.stdout.flush()


def current_id() -> str | None:
    try:
        raw = subprocess.check_output(["niri", "msg", "-j", "focused-window"], text=True)
        if not raw.strip() or raw.strip() == "null":
            return None
        return json.loads(raw).get("app_id")
    except Exception:
        return None


def main() -> None:
    last = object()
    app_id = current_id()
    emit(app_id)
    last = app_id
    try:
        proc = subprocess.Popen(
            ["niri", "msg", "-j", "event-stream"],
            stdout=subprocess.PIPE,
            text=True,
        )
    except FileNotFoundError:
        return
    assert proc.stdout is not None
    watch = (
        "WindowFocusChanged",
        "WindowsChanged",
        "WindowClosed",
        "WorkspaceActivated",
        "OverviewOpenedOrClosed",
    )
    for line in proc.stdout:
        if not any(key in line for key in watch):
            continue
        app_id = current_id()
        if app_id != last:
            last = app_id
            emit(app_id)


if __name__ == "__main__":
    main()
