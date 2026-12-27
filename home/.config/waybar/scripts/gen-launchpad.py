#!/usr/bin/env python3
"""Paint a macOS Big Sur Launchpad icon (256px squircle + 7x5 mini-apps)."""
import math
import os
import cairo

OUT = os.path.expanduser("~/.config/waybar/icons/dock/launcher.png")
SIZE = 256


def squircle(ctx, x, y, w, h, r):
    """Rounded-rect close to Apple's superellipse at this size."""
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()


def mini(ctx, x, y, s, rgb):
    r = s * 0.28
    # drop
    ctx.save()
    ctx.set_source_rgba(0, 0, 0, 0.28)
    squircle(ctx, x, y + 1.1, s, s, r)
    ctx.fill()
    ctx.restore()
    # body
    pat = cairo.LinearGradient(x, y, x, y + s)
    r0, g0, b0 = rgb
    pat.add_color_stop_rgb(0.0, min(1, r0 * 1.18), min(1, g0 * 1.18), min(1, b0 * 1.18))
    pat.add_color_stop_rgb(0.55, r0, g0, b0)
    pat.add_color_stop_rgb(1.0, r0 * 0.78, g0 * 0.78, b0 * 0.78)
    ctx.set_source(pat)
    squircle(ctx, x, y, s, s, r)
    ctx.fill()
    # top gloss
    ctx.save()
    ctx.rectangle(x, y, s, s * 0.45)
    ctx.clip()
    gloss = cairo.LinearGradient(x, y, x, y + s * 0.45)
    gloss.add_color_stop_rgba(0.0, 1, 1, 1, 0.38)
    gloss.add_color_stop_rgba(1.0, 1, 1, 1, 0.0)
    ctx.set_source(gloss)
    squircle(ctx, x, y, s, s, r)
    ctx.fill()
    ctx.restore()


def hex_rgb(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255)


# 7×5 palette inspired by the real Launchpad glyph (Mail/Safari/Messages/…)
GRID = [
    ["#FF3B30", "#FF9500", "#FFCC00", "#34C759", "#00C7BE", "#007AFF", "#5856D6"],
    ["#FF2D55", "#FF6961", "#64D2FF", "#30D158", "#0A84FF", "#BF5AF2", "#AF52DE"],
    ["#FF453A", "#FF9F0A", "#FFD60A", "#32D74B", "#64D2FF", "#5E5CE6", "#FF375F"],
    ["#AC8E68", "#8E8E93", "#636366", "#007AFF", "#30B0C7", "#FF6482", "#66D4CF"],
    ["#FFD60A", "#FF9F0A", "#FF453A", "#BF5AF2", "#0A84FF", "#30D158", "#FFD0A0"],
]


def main():
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, SIZE, SIZE)
    ctx = cairo.Context(surf)

    # Apple template padding — matches WhiteSur visual weight (~90% canvas)
    pad = 14
    plate = SIZE - pad * 2
    radius = plate * 0.225
    px, py = pad, pad - 1

    # outer drop shadow
    ctx.save()
    ctx.set_source_rgba(0, 0, 0, 0.35)
    squircle(ctx, px, py + 4, plate, plate, radius)
    ctx.fill()
    ctx.restore()

    # plate
    pat = cairo.LinearGradient(px, py, px, py + plate)
    pat.add_color_stop_rgb(0.0, 0.27, 0.27, 0.29)
    pat.add_color_stop_rgb(0.55, 0.18, 0.18, 0.20)
    pat.add_color_stop_rgb(1.0, 0.11, 0.11, 0.12)
    ctx.set_source(pat)
    squircle(ctx, px, py, plate, plate, radius)
    ctx.fill()

    # inner rim
    ctx.set_source_rgba(1, 1, 1, 0.10)
    ctx.set_line_width(1.2)
    squircle(ctx, px + 0.6, py + 0.6, plate - 1.2, plate - 1.2, radius - 0.4)
    ctx.stroke()

    # top sheen
    ctx.save()
    squircle(ctx, px, py, plate, plate, radius)
    ctx.clip()
    sheen = cairo.LinearGradient(px, py, px, py + plate * 0.42)
    sheen.add_color_stop_rgba(0.0, 1, 1, 1, 0.16)
    sheen.add_color_stop_rgba(1.0, 1, 1, 1, 0.0)
    ctx.set_source(sheen)
    ctx.paint()
    ctx.restore()

    rows, cols = 5, 7
    inset = plate * 0.13
    gap = plate * 0.035
    usable = plate - inset * 2
    cell = (usable - gap * (cols - 1)) / cols
    ox = px + inset
    oy = py + inset + plate * 0.01

    for r, row in enumerate(GRID):
        for c, color in enumerate(row):
            mini(ctx, ox + c * (cell + gap), oy + r * (cell + gap), cell, hex_rgb(color))

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    surf.write_to_png(OUT)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
