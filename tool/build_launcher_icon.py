#!/usr/bin/env python3
"""Build adaptive launcher layers from Icon.png.

Android adaptive icons use a 108dp canvas. Launchers mask that down to the
central 72dp safe zone. Layers:

  * background — artwork cover-scaled to the full 108dp canvas (no empty edges)
  * foreground — the same art drawn at 72dp in the center, so the visible disc
    is filled and the 72dp parameter is baked into the bitmap

ic_launcher.xml applies no extra inset.

Run: python3 tool/build_launcher_icon.py && dart run flutter_launcher_icons
"""

from PIL import Image, ImageFilter, ImageEnhance
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets/Roostfall_additional_assets/roost_mark.png")
OUT = os.path.join(ROOT, "assets/launcher")

CANVAS = 432  # 108dp at xxxhdpi
SAFE_DP = 72
SAFE = CANVAS * SAFE_DP // 108  # 288px


def cover(im, size):
    w, h = im.size
    scale = max(size / w, size / h)
    nw, nh = max(1, round(w * scale)), max(1, round(h * scale))
    scaled = im.resize((nw, nh), Image.Resampling.LANCZOS)
    x = (nw - size) // 2
    y = (nh - size) // 2
    return scaled.crop((x, y, x + size, y + size))


def main():
    os.makedirs(OUT, exist_ok=True)
    src = Image.open(SRC).convert("RGBA")

    bg = cover(src, CANVAS).convert("RGB")
    bg = ImageEnhance.Brightness(bg).enhance(0.70)
    bg = bg.filter(ImageFilter.GaussianBlur(radius=7))
    bg.convert("RGBA").save(os.path.join(OUT, "adaptive_background.png"), "PNG")

    inner = cover(src, SAFE)
    fg = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    offset = (CANVAS - SAFE) // 2
    fg.paste(inner, (offset, offset), inner)
    fg.save(os.path.join(OUT, "adaptive_foreground.png"), "PNG")

    cover(src, 512).save(os.path.join(OUT, "icon_full.png"), "PNG")
    print(f"108dp canvas={CANVAS}px  foreground baked at {SAFE_DP}dp = {SAFE}px")


if __name__ == "__main__":
    main()
