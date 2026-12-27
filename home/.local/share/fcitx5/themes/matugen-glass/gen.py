#!/usr/bin/env python3
"""Candidate window for fcitx5 in the style of the current macOS.

Run by matugen after it has written colors.env. The blur behind the window
comes from the compositor: EnableBlur asks for it in the shape of mask.png.
"""
import math
import pathlib

import cairo

HERE = pathlib.Path(__file__).resolve().parent
colours = dict(line.split("=", 1) for line in (HERE / "colors.env").read_text().split("\n") if "=" in line)
BG = colours.get("background", "#1c1c1e")
ACCENT = colours.get("primary", "#0a84ff")
TEXT = colours.get("on_surface", "#f5f5f7")

SHADOW, RADIUS, PAD = 18, 10, 4
EDGE = SHADOW + RADIUS + 1  # nine-patch border of the panel


def rgb(value):
    return tuple(int(value.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4))


def rounded(ctx, x, y, w, h, r):
    ctx.new_path()
    for cx, cy, start in ((x + w - r, y + r, -.5), (x + w - r, y + h - r, 0), (x + r, y + h - r, .5), (x + r, y + r, 1)):
        ctx.arc(cx, cy, r, start * math.pi, (start + .5) * math.pi)
    ctx.close_path()


def image(name, size, paint):
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    paint(cairo.Context(surface), size)
    surface.write_to_png(str(HERE / name))


dark = sum(rgb(BG)) < 1.5
# The materials of macOS menus, whatever the wallpaper.
PANEL = "#2a2a2c" if dark else "#f6f6f6"
LABEL = "#98989d" if dark else "#86868b"


def panel(ctx, size):
    inner = size - 2 * SHADOW
    for i in range(SHADOW):  # soft shadow, drawn outside the window only
        grow = SHADOW - i
        rounded(ctx, SHADOW - grow, SHADOW - grow + 3, inner + 2 * grow, inner + 2 * grow - 3, RADIUS + grow)
        ctx.set_source_rgba(0, 0, 0, 0.0016 * (i + 1))
        ctx.fill()
    rounded(ctx, SHADOW, SHADOW, inner, inner, RADIUS)
    ctx.set_operator(cairo.OPERATOR_SOURCE)
    ctx.set_source_rgba(*rgb(PANEL), 0.80 if dark else 0.84)
    ctx.fill()
    ctx.set_operator(cairo.OPERATOR_OVER)
    rounded(ctx, SHADOW + .5, SHADOW + .5, inner - 1, inner - 1, RADIUS - .5)
    ctx.set_source_rgba(*((1, 1, 1, 0.18) if dark else (0, 0, 0, 0.12)))
    ctx.set_line_width(1)
    ctx.stroke()


def mask(ctx, size):
    rounded(ctx, SHADOW, SHADOW, size - 2 * SHADOW, size - 2 * SHADOW, RADIUS)
    ctx.set_source_rgba(1, 1, 1, 1)
    ctx.fill()


def pill(ctx, size):
    rounded(ctx, 0, 0, size, size, RADIUS - PAD)
    ctx.set_source_rgb(*rgb(ACCENT))
    ctx.fill()


image("panel.png", 2 * EDGE + 8, panel)
image("mask.png", 2 * EDGE + 8, mask)
image("highlight.png", 24, pill)


def margin(section, x, y=None):
    y = x if y is None else y
    return f"[{section}]\nLeft={x}\nRight={x}\nTop={y}\nBottom={y}\n"


def background(section):
    return f"[{section}/Background]\nImage=panel.png\nColor={PANEL}\n\n" + margin(f"{section}/Background/Margin", EDGE) \
        + "\n" + margin(f"{section}/ContentMargin", SHADOW + PAD) \
        + f"\n[{section}/Highlight]\nImage=highlight.png\nColor={ACCENT}\n\n"


(HERE / "theme.conf").write_text(f"""# Written by gen.py; change that instead.
[Metadata]
Name=matugen-glass
Version=2.0
Author=desktop
Description=macOS-style candidate window
ScaleWithDPI=True

[InputPanel]
NormalColor={TEXT}
HighlightCandidateColor=#ffffff
HighlightColor={TEXT}
HighlightBackgroundColor=#00000000
LabelTextSizeFactor=72
CommentTextSizeFactor=80
Spacing=1
FullWidthHighlight=True
EnableBlur=True
BlurMask=mask.png

{"".join(f"""[InputPanel/{name}Candidate{part}Color]
Value={colour}

""" for part in ("Label", "Comment") for name, colour in (("", LABEL), ("Highlight", "#ffffffd0")))}
{margin("InputPanel/BlurMargin", SHADOW)}
{margin("InputPanel/ShadowMargin", SHADOW)}
{margin("InputPanel/TextMargin", 9, 5)}
{background("InputPanel")}{margin("InputPanel/Highlight/Margin", 9, 5)}
[Menu]
NormalColor={TEXT}
HighlightCandidateColor=#ffffff
Spacing=0

{background("Menu")}{margin("Menu/Highlight/Margin", 10, 5)}
{margin("Menu/TextMargin", 10, 5)}
[Menu/Separator]
Color={TEXT}30
""")
print("matugen-glass theme regenerated")
