#!/usr/bin/env python3
"""Grid-crop gameplay sheets and strip only the outer black fringe.

Sheets are 2x2 (or 1x4 for wood). Connected-component splits destroy
canopies and traps, so cells are used instead. Padding + overlap keep
leaves and tendrils from being sliced at cell borders.
"""

from PIL import Image
import numpy as np
import os

GP = "/Users/imoortal/flutter_projects/roostfall/assets/Roostfall_gameplay_assets"
OUT = "/Users/imoortal/flutter_projects/roostfall/assets/sprites"
os.makedirs(OUT, exist_ok=True)


def load(name):
    return Image.open(os.path.join(GP, name)).convert("RGBA")


def strip_fringe(arr):
    """Drop near-black silhouette crumbs. Leave painted interiors alone."""
    rgb = arr[:, :, :3].astype(np.float32)
    a = arr[:, :, 3].astype(np.float32)
    luma = rgb.mean(axis=2)
    a[a < 8] = 0
    opaque = a > 0
    pad = np.pad(opaque, 1, mode="constant")
    fully_inside = (
        pad[0:-2, 0:-2]
        & pad[0:-2, 1:-1]
        & pad[0:-2, 2:]
        & pad[1:-1, 0:-2]
        & pad[1:-1, 1:-1]
        & pad[1:-1, 2:]
        & pad[2:, 0:-2]
        & pad[2:, 1:-1]
        & pad[2:, 2:]
    )
    edge = opaque & ~fully_inside
    a[edge & (luma < 18) & (a < 230)] = 0
    arr[:, :, 3] = a.astype(np.uint8)
    return arr


def crop_bbox(im, pad=10, max_side=360):
    arr = strip_fringe(np.array(im))
    ys, xs = np.where(arr[:, :, 3] > 0)
    if len(xs) == 0:
        return None
    x0 = max(0, int(xs.min()) - pad)
    x1 = min(im.width - 1, int(xs.max()) + pad)
    y0 = max(0, int(ys.min()) - pad)
    y1 = min(im.height - 1, int(ys.max()) + pad)
    crop = Image.fromarray(arr).crop((x0, y0, x1 + 1, y1 + 1))
    w, h = crop.size
    m = max(w, h)
    if m > max_side:
        s = max_side / m
        crop = crop.resize(
            (max(1, int(round(w * s))), max(1, int(round(h * s)))),
            Image.Resampling.LANCZOS,
        )
    return crop


def flood_bbox(mask, sy, sx):
    h, w = mask.shape
    if not mask[sy, sx]:
        best = None
        best_d = 1e18
        ys, xs = np.where(mask)
        for y, x in zip(ys, xs):
            d = (y - sy) ** 2 + (x - sx) ** 2
            if d < best_d:
                best_d = d
                best = (y, x)
        if best is None:
            return None
        sy, sx = best
    vis = np.zeros_like(mask, dtype=bool)
    stack = [(sy, sx)]
    vis[sy, sx] = True
    minx = maxx = sx
    miny = maxy = sy
    while stack:
        y, x = stack.pop()
        if x < minx:
            minx = x
        if x > maxx:
            maxx = x
        if y < miny:
            miny = y
        if y > maxy:
            maxy = y
        for ny in (y - 1, y, y + 1):
            if ny < 0 or ny >= h:
                continue
            for nx in (x - 1, x, x + 1):
                if nx < 0 or nx >= w or vis[ny, nx] or not mask[ny, nx]:
                    continue
                vis[ny, nx] = True
                stack.append((ny, nx))
    return minx, miny, maxx, maxy


def sheet_objects(im, cols, rows):
    arr = strip_fringe(np.array(im))
    mask = arr[:, :, 3] > 0
    w, h = im.size
    cw, ch = w / cols, h / rows
    tiles = []
    for r in range(rows):
        for c in range(cols):
            sx = int((c + 0.5) * cw)
            sy = int((r + 0.5) * ch)
            box = flood_bbox(mask, min(h - 1, sy), min(w - 1, sx))
            if box is None:
                tiles.append(None)
                continue
            x0, y0, x1, y1 = box
            tiles.append(Image.fromarray(arr).crop((x0, y0, x1 + 1, y1 + 1)))
    return tiles


def save(im, name):
    if im is None:
        print("SKIP", name)
        return
    im.save(os.path.join(OUT, name), "PNG", optimize=True)
    print(f"{name:28s} {im.size[0]:4d}x{im.size[1]}")


def main():
    singles = {
        "Main_White_Chicken_asset.webp": ("chicken_main.png", 380),
        "Night_Shadow_Enemy_asset.webp": ("shadow.png", 300),
        "Shadow_Chaser_asset.webp": ("chaser.png", 360),
        "Glowing_Egg_asset.webp": ("egg.png", 280),
        "Golden_Egg_asset.webp": ("egg_gold.png", 280),
        "Broken_Egg_asset.webp": ("egg_broken.png", 300),
        "Light_Crystal_asset.webp": ("crystal.png", 240),
        "Large_Gold_Coin_asset.webp": ("coin_large.png", 240),
        "Lantern_asset.webp": ("lantern.png", 260),
        "Charging_Lamp_asset.webp": ("lamp.png", 260),
        "Light_Altar_asset.webp": ("altar.png", 300),
        "Moon_Totem_asset.webp": ("totem.png", 300),
        "Night_Nest_asset.webp": ("nest.png", 300),
        "Final_Coop_asset.webp": ("coop.png", 340),
        "Closed_Gate_asset.webp": ("gate.png", 320),
        "Large_Moon_Gate_asset.webp": ("moon_gate.png", 320),
        "Barn_asset.webp": ("barn.png", 320),
        "Night_House_asset.webp": ("house.png", 320),
        "Broken_Cart_asset.webp": ("cart.png", 300),
        "Fallen_Tree_asset.webp": ("fallen_tree.png", 300),
        "Wooden_Signpost_asset.webp": ("signpost.png", 280),
    }
    for src, (dst, side) in singles.items():
        save(crop_bbox(load(src), pad=12, max_side=side), dst)

    grids = {
        "Additional_Chicken_Set_asset.webp": ("chicken", 2, 2, 320),
        "Coin_Set_asset.webp": ("coin", 2, 2, 200),
        "Tree_Set_asset.webp": ("tree", 2, 2, 280),
        "Bush_Set_asset.webp": ("bush", 2, 2, 260),
        "Rock_Set_asset.webp": ("rock", 2, 2, 240),
        "Night_Plant_Set_asset.webp": ("plant", 2, 2, 260),
        "Night_Trap_Set_asset.webp": ("trap", 2, 2, 260),
    }
    for src, (prefix, cols, rows, side) in grids.items():
        for i, cell in enumerate(sheet_objects(load(src), cols, rows)):
            save(crop_bbox(cell, pad=10, max_side=side) if cell else None, f"{prefix}_{i}.png")

    wood_names = ["crate", "planks", "logs", "fence"]
    for n, cell in zip(wood_names, sheet_objects(load("Wooden_Obstacle_Set_asset.webp"), 1, 4)):
        save(crop_bbox(cell, pad=10, max_side=280) if cell else None, f"{n}.png")
    print("done")


if __name__ == "__main__":
    main()
