#!/usr/bin/env python3
"""Generates the Lantern Lake map (data/maps/camp.map) and a preview image.

Run from the project root:  python3 tools/art/generate_map.py [--preview]
Deterministic. About three times the first camp, in five regions around the lake:
  centre  the lake with its island and dock, the camp on the south shore, five lantern posts
  north   pine hills above a line of cliffs, a waterfall feeding a creek into the lake
  east    the river (fed by the lake's outflow) and the marsh beyond it, with pools and reeds
  south   the flower meadow: apple and linden trees, berries, hazel
  west    Pebble Cove: a second, rocky lake with a sandy beach, driftwood and mint
[regions] holds one letter per tile: c n e s w, plus m (marsh pool water) and v (cove water).
The layout is designed; vegetation and pickups are scattered by seeded noise around it.
--preview writes build/art_preview/map_camp.png (whole map at 1x with props).
Legend: data/maps/README.md.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixelart import Canvas, hash2

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "data", "maps", "camp.map")
W, H = 128, 84
LAKE = (64.0, 39.5, 17.0, 9.0)      # centre x, y, radius x, y (tiles)
ISLAND = (75.0, 37.5, 2.4, 1.7)
COVE = (11.0, 46.0, 10.0, 13.0)
CAMP = (63, 58)
CLIFF_Y = 12
WATERFALL_X = 57
SEED = 17


def smooth_noise(x, y, scale, seed):
    """Bilinear value noise in 0..1 (soft, blob-shaped regions instead of blocky cells)."""
    fx, fy = x / scale, y / scale
    x0, y0 = int(math.floor(fx)), int(math.floor(fy))
    tx, ty = fx - x0, fy - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    a, b = hash2(x0, y0, seed), hash2(x0 + 1, y0, seed)
    c, d = hash2(x0, y0 + 1, seed), hash2(x0 + 1, y0 + 1, seed)
    return (a + (b - a) * tx) * (1 - ty) + (c + (d - c) * tx) * ty


def river_x(y):
    return 104 + 2.4 * math.sin(y / 6.5) + 1.2 * math.sin(y / 2.7)


def region(x, y):
    if y < CLIFF_Y + 1:
        return "n"
    if x >= river_x(y) - 1:
        return "e"
    if x < 30:
        return "w"
    if y > 65:
        return "s"
    return "c"


def build():
    g = [["." for _ in range(W)] for _ in range(H)]
    o = [["_" for _ in range(W)] for _ in range(H)]
    rg = [[region(x, y) for x in range(W)] for y in range(H)]

    def inside(x, y):
        return 0 <= x < W and 0 <= y < H

    def ellipse_water(cx, cy, rx, ry, wob, seed):
        for y in range(H):
            for x in range(W):
                d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2
                if d < 1.0 + (smooth_noise(x, y, 3.0, seed) - 0.5) * wob:
                    g[y][x] = "~"

    # forest floor near the map edges and between regions, rocky ground in the hills, marsh grass
    for y in range(H):
        for x in range(W):
            edge = min(x, y, W - 1 - x, H - 1 - y)
            band = 2 + smooth_noise(x, y, 4.0, SEED + 1) * 2 if rg[y][x] == "s" else 3 + smooth_noise(x, y, 4.0, SEED + 1) * 6
            if edge < band:
                g[y][x] = ":"
            if rg[y][x] == "n" and smooth_noise(x, y, 5.0, SEED + 2) > 0.45:
                g[y][x] = ":" if smooth_noise(x, y, 3.0, SEED + 3) < 0.55 else "^"
            if rg[y][x] == "c" and smooth_noise(x, y, 6.0, SEED + 4) > 0.72 and math.hypot(x - CAMP[0], y - CAMP[1]) > 13:
                g[y][x] = ":"
            if rg[y][x] == "e" and x > river_x(y) + 3:
                g[y][x] = ","
    # the lake, its island, the west cove with a sandy beach
    ellipse_water(*LAKE, 0.5, SEED)
    ix, iy, irx, iry = ISLAND
    for y in range(H):
        for x in range(W):
            if ((x + 0.5 - ix) / irx) ** 2 + ((y + 0.5 - iy) / iry) ** 2 < 1.0:
                g[y][x] = "."
    cx, cy, crx, cry = COVE
    for y in range(H):
        for x in range(W):
            d = ((x + 0.5 - cx) / (crx + 3.2)) ** 2 + ((y + 0.5 - cy) / (cry + 3.2)) ** 2
            if d < 1.0 + (smooth_noise(x, y, 3.0, SEED + 5) - 0.5) * 0.3:
                g[y][x] = "s"
            elif x < 31 and g[y][x] == ":" and 20 < y < 72 and smooth_noise(x, y, 4.0, SEED + 6) > 0.6:
                g[y][x] = "^"
    ellipse_water(cx, cy, crx, cry, 0.45, SEED + 7)
    # creek from the waterfall down into the lake
    for y in range(CLIFF_Y + 1, int(LAKE[1])):
        x = int(round(WATERFALL_X + 1.5 * math.sin(y / 3.2)))
        for dx in (0, 1):
            g[y][x + dx] = "~"
    # the river along the east side, and the lake's outflow into it
    for y in range(H):
        x0 = int(round(river_x(y)))
        for x in range(x0 - 1, x0 + 2):
            g[y][x] = "~"
    for x in range(int(LAKE[0] + LAKE[2]) - 2, int(river_x(44))):
        y = int(round(44 + 1.6 * math.sin(x / 4.0)))
        g[y][x] = "~"
        g[y + 1][x] = "~"
    # marsh pools east of the river
    for (px, py, pr) in ((113, 24, 2.6), (120, 33, 3.2), (112, 41, 2.2), (119, 50, 2.8), (114, 70, 2.4), (122, 74, 2.0)):
        for y in range(H):
            for x in range(W):
                if ((x + 0.5 - px) / pr) ** 2 + ((y + 0.5 - py) / (pr * 0.8)) ** 2 < 1.0 + (hash2(x, y, 9) - 0.5) * 0.4:
                    g[y][x] = "~"
                    rg[y][x] = "m"   # marsh pool water (its own fish)
    for y in range(H):
        for x in range(W):
            if g[y][x] == "~" and x < 30:
                rg[y][x] = "v"       # Pebble Cove water

    def trail(pts):
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            n = int(max(abs(bx - ax), abs(by - ay)) * 2) + 1
            for i in range(n + 1):
                t = i / n
                x, y = int(round(ax + (bx - ax) * t)), int(round(ay + (by - ay) * t))
                for (dx, dy) in ((0, 0), (1, 0), (0, 1), (1, 1)):
                    if inside(x + dx, y + dy) and g[y + dy][x + dx] not in "~#":
                        g[y + dy][x + dx] = "="

    def bridge(x0, x1, y0, y1):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if inside(x, y) and g[y][x] == "~":
                    g[y][x] = "#"

    # dock: 2 tiles wide from the south shore, 5 tiles into the lake
    dock_x = 62
    shore_y = max(y for y in range(H) if g[y][dock_x] == "~" and y < 52)
    for y in range(shore_y - 4, shore_y + 1):
        for x in (dock_x, dock_x + 1):
            g[y][x] = "#"
    dock_root = (dock_x, shore_y + 1)
    # bridges: over the outflow, over the river (twice), over the creek
    ob_x = 90
    bridge(ob_x, ob_x + 1, 38, 50)
    for by in (30, 62):
        bridge(int(river_x(by)) - 3, int(river_x(by)) + 3, by, by + 1)
    bridge(WATERFALL_X - 2, WATERFALL_X + 3, 24, 25)
    trail([(CAMP[0], CAMP[1] - 2), (dock_root[0] + 0.5, dock_root[1] + 1), (dock_root[0], dock_root[1])])
    trail([(CAMP[0] + 1, CAMP[1] + 2), (66, 66), (64, 74), (60, 83)])                       # south meadow
    trail([(CAMP[0] - 3, CAMP[1]), (50, 60), (38, 58), (26, 53)])                            # west cove
    trail([(CAMP[0] + 3, CAMP[1]), (76, 56), (86, 52), (ob_x, 50), (ob_x, 38), (96, 34),
           (int(river_x(30)) - 4, 30)])                                                      # east, over the outflow
    trail([(int(river_x(30)) + 4, 30), (114, 30), (118, 22)])                                # into the marsh
    trail([(76, 56), (92, 62), (int(river_x(62)) - 4, 62)])
    trail([(int(river_x(62)) + 4, 62), (118, 64)])
    trail([(50, 60), (46, 48), (44, 34), (46, 26), (WATERFALL_X - 3, 24.5)])                 # up the west side
    trail([(46, 26), (45, CLIFF_Y + 1), (45, CLIFF_Y - 1), (40, 5), (30, 3)])                # through the gap
    trail([(WATERFALL_X + 4, 24.5), (70, 22), (82, 24)])
    # cliffs along the hills' edge, with a gap for the path and the waterfall on the creek
    for x in range(26, 100, 2):
        if 43 <= x <= 47 or WATERFALL_X - 2 <= x <= WATERFALL_X + 2:
            continue
        if g[CLIFF_Y][x] in "~#=" or x >= river_x(CLIFF_Y) - 3:
            continue
        o[CLIFF_Y][x] = "H"
    o[CLIFF_Y][WATERFALL_X] = "V"
    for x in range(WATERFALL_X - 1, WATERFALL_X + 3):
        for y in range(CLIFF_Y - 1, CLIFF_Y + 1):
            if g[y][x] != "~":
                g[y][x] = "^"

    def free(x, y, r=0):
        for yy in range(y - r, y + r + 1):
            for xx in range(x - r, x + r + 1):
                if not inside(xx, yy) or o[yy][xx] != "_":
                    return False
        return True

    def near(x, y, ch, r):
        for yy in range(y - r, y + r + 1):
            for xx in range(x - r, x + r + 1):
                if inside(xx, yy) and g[yy][xx] == ch:
                    return True
        return False

    def near_obj(x, y, chs, r):
        return any(inside(xx, yy) and o[yy][xx] in chs for yy in range(y - r, y + r + 2) for xx in range(x - r, x + r + 1))

    def land(x, y):
        return inside(x, y) and g[y][x] in ".:^,"

    # camp
    camp_items = {(CAMP[0], CAMP[1]): "F", (CAMP[0] - 4, CAMP[1] - 2): "Z", (CAMP[0] + 4, CAMP[1] - 2): "C",
                  (CAMP[0] - 4, CAMP[1] + 2): "N", (CAMP[0], CAMP[1] + 2): "l", (CAMP[0] + 2, CAMP[1] + 4): "P",
                  (CAMP[0] + 5, CAMP[1] + 2): "K"}
    for (x, y), ch in camp_items.items():
        o[y][x] = ch

    # five lantern posts around the big lake: south (near camp), west, north, east shores and the island
    def shore_spot(tx, ty):
        best, bd = None, 1e9
        for y in range(CLIFF_Y + 2, 52):
            for x in range(36, 92):
                if land(x, y) and g[y][x] != "=" and near(x, y, "~", 1) and not near(x, y, "#", 2) and free(x, y, 1):
                    d = (x - tx) ** 2 + (y - ty) ** 2
                    if d < bd:
                        best, bd = (x, y), d
        return best
    for (tx, ty) in ((67, 50), (46, 38), (66, 29), (82, 37)):
        x, y = shore_spot(tx, ty)
        o[y][x] = "L"
    o[int(ISLAND[1])][int(ISLAND[0])] = "L"

    cells = [(x, y) for y in range(H) for x in range(W)]
    order = sorted(cells, key=lambda c: hash2(c[0], c[1], SEED + 7))
    trees = []

    def camp_dist(x, y):
        return math.hypot(x - CAMP[0], (y - CAMP[1]) * 1.2)

    # trees, by region
    for (x, y) in order:
        if not land(x, y) or not free(x, y) or camp_dist(x, y) < 8 or near(x, y, "=", 1) or near(x, y, "~", 1) \
                or near(x, y, "#", 2) or near_obj(x, y, "LHVK", 3) or CLIFF_Y - 1 <= y <= CLIFF_Y + 2:
            continue
        r_ = rg[y][x]
        forest = g[y][x] in ":^"
        p = {"n": 0.5, "c": 0.07, "s": 0.03, "e": 0.06, "w": 0.06}[r_]
        if forest:
            p = 0.55
        elif r_ == "c" and smooth_noise(x, y, 6.0, SEED + 3) > 0.6 and y < 64:
            p = 0.16   # small groves in the meadow around the lake
        if hash2(x, y, SEED + 11) > p:
            continue
        if any(math.hypot(x - tx, (y - ty) * 1.3) < (2.6 if forest else (5.0 if r_ == "s" else 3.4)) for tx, ty in trees):
            continue
        h = hash2(x, y, SEED + 12)
        if r_ == "n":
            ch = "A" if h < 0.5 else "I" if h < 0.85 else "W"
        elif r_ == "s" and not forest:
            ch = "Q" if h < 0.32 else "U" if h < 0.52 else "T" if h < 0.7 else "O" if h < 0.85 else "W"
        elif r_ == "e":
            ch = "W" if h < 0.55 else "Y" if h < 0.8 else "A"
        elif forest:
            ch = "A" if h < 0.38 else "I" if h < 0.6 else "T" if h < 0.74 else "W" if h < 0.86 else "O" if h < 0.94 else "Y"
        else:
            ch = "T" if h < 0.22 else "W" if h < 0.45 else "O" if h < 0.62 else "Y" if h < 0.74 else "A" if h < 0.88 else "Q"
        o[y][x] = ch
        trees.append((x, y))
    o[int(ISLAND[1]) - 1][int(ISLAND[0]) + 1] = "W"

    # undergrowth, rocks, logs, flowers, reeds, mint, lily pads
    for (x, y) in order:
        if o[y][x] != "_":
            continue
        h = hash2(x, y, SEED + 21)
        r_ = rg[y][x]
        if g[y][x] == "~":
            if (near(x, y, ".", 1) or near(x, y, ":", 1) or near(x, y, ",", 1)) and h < 0.09 and not near(x, y, "#", 1):
                o[y][x] = "o"
            continue
        if g[y][x] in "=#":
            continue
        if g[y][x] == "s":
            if h < 0.03:
                o[y][x] = "r"
            continue
        if near(x, y, "~", 1) and not near(x, y, "#", 1):
            if h < (0.36 if r_ == "e" else 0.2):
                o[y][x] = "h"
            elif h < (0.44 if r_ in "ew" else 0.23):
                o[y][x] = "M"   # mint likes wet ground
            continue
        if camp_dist(x, y) < 5 or CLIFF_Y - 1 <= y <= CLIFF_Y + 1:
            continue
        forest = g[y][x] in ":^"
        if not free(x, y, 1) and h > 0.1:
            continue
        if r_ == "n":
            o[y][x] = "R" if h < 0.03 and free(x + 1, y) else "r" if h < 0.08 else "f" if h < 0.13 else "m" if h < 0.15 else "_"
        elif r_ == "s" and not forest:
            o[y][x] = "*" if h < 0.16 else "\"" if h < 0.24 else "B" if h < 0.26 else "J" if h < 0.275 else "b" if h < 0.285 else "_"
        elif r_ == "e":
            o[y][x] = "\"" if h < 0.1 else "b" if h < 0.13 else "*" if h < 0.15 else "_"
        elif forest:
            o[y][x] = "f" if h < 0.07 else "b" if h < 0.1 else "m" if h < 0.12 else "B" if h < 0.13 else \
                "J" if h < 0.14 else "r" if h < 0.155 else "s" if h < 0.165 else \
                "l" if h < 0.17 and free(x - 1, y) and free(x + 1, y) else "_"
        else:
            o[y][x] = "\"" if h < 0.05 else "*" if h < 0.09 else "b" if h < 0.105 else "B" if h < 0.115 else \
                "r" if h < 0.125 else "R" if h < 0.13 and free(x + 1, y) else "_"

    # pickups
    def scatter(ch, count, ok, reverse=False):
        n = 0
        for (x, y) in (order[::-1] if reverse else order):
            if n >= count:
                return
            if g[y][x] not in "~#=" and free(x, y, 1) and ok(x, y):
                o[y][x] = ch
                n += 1

    near_tree = lambda x, y: any(abs(x - tx) <= 2 and 0 <= y - ty <= 2 for tx, ty in trees)
    scatter("w", 8, lambda x, y: 4 <= camp_dist(x, y) < 10)                                  # branches near camp
    scatter("w", 70, lambda x, y: camp_dist(x, y) >= 10 and near_tree(x, y), True)
    scatter("w", 10, lambda x, y: g[y][x] == "s")                                              # driftwood on the beach
    scatter("n", 6, lambda x, y: 5 <= camp_dist(x, y) < 12)                                  # stones near camp
    scatter("n", 30, lambda x, y: rg[y][x] == "n" or g[y][x] == "^", True)
    scatter("n", 24, lambda x, y: camp_dist(x, y) >= 12 and (near(x, y, "~", 2) or g[y][x] == ":"))
    scatter("\"", 12, lambda x, y: 6 <= camp_dist(x, y) < 15)                                # fibre near camp
    scatter("m", 18, lambda x, y: g[y][x] == ":" and near_tree(x, y))                         # mushrooms
    scatter("B", 5, lambda x, y: g[y][x] == "." and 10 <= camp_dist(x, y) < 24, True)        # berries
    scatter("M", 4, lambda x, y: near(x, y, "~", 2) and 8 <= camp_dist(x, y) < 22)           # mint near camp
    return g, o, rg


def write(g, o, rg):
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w") as f:
        f.write("# Lantern Lake - GENERATED by tools/art/generate_map.py. 1 char = 16 px tile. Legend: README.md\n")
        for name, grid in (("ground", g), ("objects", o), ("regions", rg)):
            f.write("[%s]\n" % name)
            for row in grid:
                f.write("".join(row) + "\n")


PROPS = {"A": ("pine_a.png", 5), "I": ("pine_b.png", 5), "T": ("oak_a.png", 6), "Y": ("oak_b.png", 6),
         "W": ("birch.png", 5), "O": ("autumn.png", 6), "Q": ("apple_tree.png", 6), "U": ("linden.png", 6),
         "b": ("bush.png", 3), "B": ("berry_bush.png", 3), "J": ("hazel.png", 3), "M": ("mint.png", 1),
         "f": ("fern.png", 2), "h": ("reeds.png", 2), "o": ("lily_pads.png", 3), "m": ("mushrooms.png", 1),
         "r": ("rock_small.png", 3), "R": ("rock_big.png", 3), "l": ("log.png", 3), "s": ("stump.png", 2),
         "*": ("flowers.png", 1), "\"": ("tall_grass.png", 1), "w": ("branch.png", 1), "F": ("campfire.png", 3),
         "Z": ("bedroll.png", 3), "K": ("chopping_block.png", 3), "n": ("pebbles.png", 1), "C": ("crate.png", 3),
         "N": ("notice_board.png", 2), "L": ("lantern_post.png", 2), "H": ("cliff.png", 3), "V": ("waterfall.png", 3)}


def preview(g, o):
    """Renders the map like the game does (auto-tiles + y-sorted props) into one PNG."""
    from generate_art import assets
    a = assets()
    atlas = a["tiles.png"]
    T = 16
    cv = Canvas(W * T, H * T)

    def gat(x, y):
        return g[y][x] if 0 <= x < W and 0 <= y < H else ":"

    def mask(x, y, chs):
        m = 0
        if gat(x, y - 1) in chs: m |= 1
        if gat(x + 1, y) in chs: m |= 2
        if gat(x, y + 1) in chs: m |= 4
        if gat(x - 1, y) in chs: m |= 8
        return m
    for y in range(H):
        for x in range(W):
            ch = g[y][x]
            h = hash2(x, y, 7)
            col, row = int(h * 8), 0
            if ch == ":":
                col = 8 + int(h * 8)
            elif ch == "=":
                col, row = mask(x, y, "="), 1
            elif ch == "~":
                col, row = mask(x, y, "~#"), 2
            elif ch == "#":
                col, row = mask(x, y, "#"), 5
            elif ch == "s":
                col, row = mask(x, y, "s~"), 6
            elif ch == "^":
                col, row = mask(x, y, "^"), 7
            elif ch == ",":
                col, row = int(h * 8), 8
            elif hash2(x + 91, y + 17, 7) < 0.06:
                row = 4
            for yy in range(T):
                for xx in range(T):
                    cv.px[y * T + yy][x * T + xx] = atlas.px[row * T + yy][col * T + xx]
    items = sorted((y, x, o[y][x]) for y in range(H) for x in range(W) if o[y][x] in PROPS)
    for y, x, ch in items:
        tex, pad = PROPS[ch]
        s = a[tex]
        if ch == "V":   # first frame of the waterfall strip
            s = Canvas(36, 56)
            s.blit(a["waterfall.png"], 0, 0)
        bx, by = x * T + 8, y * T + T - 2
        cv.blit(s, bx - s.w // 2, by - s.h + pad)
    path = os.path.join(ROOT, "build", "art_preview", "map_camp.png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    cv.save(path)
    return path


def main():
    g, o, rg = build()
    write(g, o, rg)
    print("OK: wrote %s (%dx%d)" % (os.path.relpath(OUT, ROOT), W, H))
    if "--preview" in sys.argv:
        print("preview:", preview(g, o))


if __name__ == "__main__":
    main()
