#!/usr/bin/env python3
"""Generates assets/brand/icon.png (1024, no alpha) + icon_foreground.png (adaptive)."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "brand"
S = 1024
CORAL, MAGENTA, BG = (255, 90, 95), (230, 52, 122), (14, 11, 16)


def gradient(size):
    g = Image.new("RGB", (size, size))
    px = g.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * size)
            px[x, y] = tuple(int(CORAL[i] * (1 - t) + MAGENTA[i] * t) for i in range(3))
    return g


def figure(draw, cx, cy, s, color=(255, 255, 255)):
    """'Strike a pose' figure: one arm up, one hand on hip, hip popped."""
    w = int(46 * s)
    j = lambda x, y: (cx + x * s, cy + y * s)
    draw.ellipse([*j(-38, -300), *j(38, -224)], fill=color)               # head
    lines = [
        [j(0, -205), j(18, -40)],                                         # torso
        [j(0, -185), j(-95, -260), j(-120, -370)],                         # arm up
        [j(8, -170), j(95, -120), j(40, -60)],                             # hand on hip
        [j(18, -40), j(-40, 120), j(-60, 270)],                            # leg
        [j(18, -40), j(80, 110), j(60, 270)],                              # leg
    ]
    for pts in lines:
        draw.line(pts, fill=color, width=w, joint="curve")
        for p in pts:
            r = w / 2
            draw.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=color)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # Full icon: gradient rounded square on dark bg (stores mask the corners)
    big = 4 * S // 4
    icon = gradient(big)
    d = ImageDraw.Draw(icon)
    figure(d, big // 2 + 18, big // 2 + 52, 1.05)
    icon.save(OUT / "icon.png")

    # Adaptive foreground: figure only, inside the 66% safe zone, transparent
    fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    grad = gradient(S).convert("RGBA")
    mask = Image.new("L", (S, S), 0)
    figure(ImageDraw.Draw(mask), S // 2 + 12, S // 2 + 38, 0.72, color=255)
    fg.paste(grad, (0, 0), mask)
    fg.save(OUT / "icon_foreground.png")
    print("wrote", OUT / "icon.png", OUT / "icon_foreground.png")


if __name__ == "__main__":
    main()
