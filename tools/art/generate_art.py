#!/usr/bin/env python3
"""Generates Lantern Lake's ORIGINAL pixel art (top-down 3/4 view) into assets/pixel/.

Run from the project root:  python3 tools/art/generate_art.py [--preview]
Deterministic: same code -> same PNGs. --preview also writes 4x-scaled copies to build/art_preview/.
Style and toolkit follow DiscoDino (tools/art/pixelart.py): 16 px tiles, light from the upper left,
ramp shading with narrow ordered dithering, 1 px dark outlines.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import animals_art
import events_art
import items_art
import world2_art
from pixelart import Canvas, Ellipse, Rng, darken, hash2, hexc, mix, ramp_pick, render_shapes

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "pixel")
PREVIEW = os.path.join(ROOT, "build", "art_preview")
T = 16  # tile size

# ---------------------------------------------------------------- palette (warm, cosy forest)
P = {k: hexc(v) for k, v in {
    "out": "1d1a1c",
    "g0": "1c3a2a", "g1": "2a5536", "g2": "3b7340", "g3": "53934a", "g4": "78b457", "g5": "a8d46a",
    "gr0": "3f763a", "gr1": "4b8640", "gr2": "5a9647", "gr3": "6ba851", "gr4": "8cc160",
    "ff0": "3a4a2c", "ff1": "465733", "ff2": "53643a", "ff3": "6b6a3e", "ffn": "8a6a3c",
    "b0": "2b1a13", "b1": "46291b", "b2": "673f26", "b3": "8b5a34", "b4": "b07a46",
    "d0": "7c5d3b", "d1": "9c7a50", "d2": "b99566", "d3": "d3b484", "d4": "e6cfa0",
    "s0": "34333b", "s1": "4f4e57", "s2": "706f74", "s3": "96938c", "s4": "bdb8aa",
    "w0": "1b4058", "w1": "255c79", "w2": "347a97", "w3": "5aa7bd", "w4": "a9dde3",
    "sand0": "b99a68", "sand1": "d2b784", "sand2": "e5d09f",
    "pl0": "4a2e1c", "pl1": "6e4528", "pl2": "8f5e36", "pl3": "b07c4a", "pl4": "c99a62",
    "fl_w": "eeeef4", "fl_y": "f2d45c", "fl_p": "d97aa0", "fl_b": "8fa8e8",
}.items()}
LEAF = [P["g0"], P["g1"], P["g2"], P["g3"], P["g4"], P["g5"]]
BIRCH_LEAF = [hexc("2b4a26"), hexc("43702f"), hexc("679a3c"), hexc("93c254"), hexc("c2e07a"), hexc("e6f2a4")]
AUTUMN = [hexc("4a2210"), hexc("7a3414"), hexc("a8501c"), hexc("d27a2a"), hexc("eda548"), hexc("f8d07e")]
CONIFER = [hexc("12291f"), hexc("1b3a2c"), hexc("27503a"), hexc("366a48"), hexc("4f8a58")]
BARK = [P["b0"], P["b1"], P["b2"], P["b3"], P["b4"]]
BIRCH_BARK = [hexc("8f8a80"), hexc("bdb7aa"), hexc("dcd6c8"), hexc("eeeae0"), hexc("faf8f2")]
STONE = [P["s0"], P["s1"], P["s2"], P["s3"], P["s4"]]
OUTLINE_LEAF = hexc("13261c")
SHADOW = (12, 28, 16, 90)


# ---------------------------------------------------------------- tiles

def grass_tile(seed, flowers=0, forest=False):
    """Calm grass (one main tone, soft patches, a few tufts) or forest floor with needles."""
    c = Canvas(T, T)
    if forest:
        main, alt, tuft, spark = P["ff1"], P["ff2"], P["ff0"], P["ffn"]
    else:
        main, alt, tuft, spark = P["gr2"], P["gr3"], P["gr1"], P["gr4"]
    for y in range(T):
        for x in range(T):
            n = hash2((x // 4) % 4, (y // 4) % 4, seed) * 0.7 + hash2(x, y, seed + 3) * 0.3
            c.set(x, y, alt if n > 0.78 else main)
    r = Rng(seed * 31 + 5)
    for _ in range(r.int(3, 5) if forest else r.int(1, 3)):
        x, y = r.int(1, T - 4), r.int(2, T - 3)
        c.set(x, y, tuft)
        c.set(x + 2, y - 1, tuft)
        c.set(x + 1, y + 1, tuft)
        c.set(x + 2, y, tuft)
    if forest:   # fallen needles: short diagonal strokes
        for _ in range(r.int(3, 6)):
            x, y = r.int(1, T - 3), r.int(1, T - 3)
            col = P["ffn"] if r.chance(0.6) else P["ff3"]
            c.set(x, y, col)
            c.set(x + 1, y + (1 if r.chance(0.5) else -1), col)
    elif r.chance(0.5):
        c.set(r.int(1, T - 2), r.int(1, T - 2), spark)
    for _ in range(flowers):
        x, y = r.int(1, T - 2), r.int(1, T - 2)
        col = [P["fl_w"], P["fl_y"], P["fl_p"], P["fl_b"]][r.int(0, 3)]
        c.set(x, y, col)
        c.set(x + 1, y + 1, P["gr0"])
    return c


def mask_inside(x, y, mask, inset, seed):
    """True if pixel is inside the connected region for 4-bit neighbour mask (N1 E2 S4 W8)."""
    wob = int(hash2(x, y, seed) * 2)
    d_n = y if not (mask & 1) else 99
    d_e = T - 1 - x if not (mask & 2) else 99
    d_s = T - 1 - y if not (mask & 4) else 99
    d_w = x if not (mask & 8) else 99
    ins = inset + (wob if inset > 0 else 0)
    if not (mask & 1) and not (mask & 8) and (x + y) < ins * 2 + 1:
        return False
    if not (mask & 1) and not (mask & 2) and ((T - 1 - x) + y) < ins * 2 + 1:
        return False
    if not (mask & 4) and not (mask & 8) and (x + (T - 1 - y)) < ins * 2 + 1:
        return False
    if not (mask & 4) and not (mask & 2) and ((T - 1 - x) + (T - 1 - y)) < ins * 2 + 1:
        return False
    return min(d_n, d_e, d_s, d_w) >= ins


def path_tile(mask, seed):
    c = grass_tile(seed + 300)
    for y in range(T):
        for x in range(T):
            if mask_inside(x, y, mask, 2, seed):
                n = hash2(x, y, seed + 11)
                col = P["d2"] if n < 0.6 else (P["d1"] if n < 0.85 else P["d3"])
                edge = not mask_inside(x, y, mask, 3, seed)
                c.set(x, y, P["d1"] if edge else col)
    r = Rng(seed + mask * 7)
    for _ in range(3):
        x, y = r.int(3, T - 4), r.int(3, T - 4)
        if mask_inside(x, y, mask, 3, seed):
            c.set(x, y, P["s3"])
            c.set(x, y + 1, P["d0"])
    return c


def water_tile(mask, seed, frame=0):
    c = grass_tile(seed + 500)
    for y in range(T):
        for x in range(T):
            if mask_inside(x, y, mask, 1, seed):
                c.set(x, y, P["sand1"] if hash2(x, y, seed) < 0.7 else P["sand2"])
            if mask_inside(x, y, mask, 3, seed):
                c.set(x, y, P["w0"])
            if mask_inside(x, y, mask, 4, seed):
                c.set(x, y, P["w1"] if mask_inside(x, y, mask, 6, seed) else P["w2"])
    ripples(c, mask, seed, frame)
    for y in range(T):   # foam at the waterline
        for x in range(T):
            if mask_inside(x, y, mask, 3, seed) and not mask_inside(x, y, mask, 4, seed):
                if hash2(x, y, seed + frame) < 0.3:
                    c.set(x, y, P["w4"] if hash2(x, y, 3) < 0.5 else P["w3"])
    return c


def ripples(c, mask, seed, frame):
    r = Rng(seed + 90)
    for _ in range(3):
        x, y = r.int(2, T - 6), r.int(3, T - 3)
        x = (x + frame * 2) % (T - 4)
        if all(mask_inside(x + k, y, mask, 5, seed) for k in range(4)):
            for k in range(3):
                c.set(x + k, y, P["w2"])
            c.set(x + 1, y, P["w3"])


def dock_tile(mask, seed):
    """Wooden planks over water (dock, bridge). Planks run across; exposed sides get a dark beam
    and posts. `mask` = neighbouring dock cells (N1 E2 S4 W8)."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            c.set(x, y, P["w1"] if hash2(x, y, seed) < 0.85 else P["w2"])
    x0 = 0 if mask & 8 else 2
    x1 = T if mask & 2 else T - 2
    for y in range(T):
        board = y // 4
        for x in range(x0, x1):
            gap = y % 4 == 3
            lit = 0.62 + (hash2(x // 5 + board * 7, board, seed) - 0.5) * 0.3 - (x - x0) / T * 0.15
            col = P["pl0"] if gap else ramp_pick([P["pl1"], P["pl2"], P["pl3"], P["pl4"]], lit, x, y)
            if not gap and hash2(x, y, seed + 5) < 0.04:
                col = P["pl1"]   # knots
            c.set(x, y, col)
    if not mask & 8:
        for y in range(T):
            c.set(x0, y, P["pl0"])
            c.set(x0 - 1, y, P["out"])
    if not mask & 2:
        for y in range(T):
            c.set(x1 - 1, y, P["pl0"])
            c.set(x1, y, P["out"])
    if not mask & 4:   # far (south) end: the beam face and posts in the water
        for x in range(x0, x1):
            c.set(x, T - 3, P["pl1"])
            c.set(x, T - 2, P["pl0"])
            c.set(x, T - 1, P["out"])
    for px in (x0, x1 - 2):
        if not mask & 4 or not (mask & (8 if px == x0 else 2)):
            for y in range(T - 3, T):
                c.set(px, y, P["b1"])
                c.set(px + 1, y, P["b2"])
    return c


def tiles_atlas():
    """Row 0: grass 0-7, forest floor 8-15. Row 1: trail masks. Rows 2-3: water masks (2 frames).
    Row 4: flower grass 0-7. Row 5: dock / bridge masks."""
    atlas = Canvas(T * 16, T * 9)
    for i in range(8):
        atlas.blit(grass_tile(i + 1), i * T, 0)
        atlas.blit(grass_tile(i + 40, forest=True), (8 + i) * T, 0)
    for m in range(16):
        atlas.blit(path_tile(m, 70 + m), m * T, T)
        atlas.blit(water_tile(m, 120 + m, 0), m * T, T * 2)
        atlas.blit(water_tile(m, 120 + m, 1), m * T, T * 3)
        atlas.blit(dock_tile(m, 160 + m), m * T, T * 5)
    for i in range(8):
        atlas.blit(grass_tile(i + 200, flowers=2 + (i % 3)), i * T, T * 4)
    atlas.blit(world2_art.tile_rows(grass_tile), 0, T * 6)   # rows 6-8: sand, rocky ground, marsh grass
    return atlas


# ---------------------------------------------------------------- vegetation

def shadow(cv, cx, cy, rx, ry):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                if 0 <= x < cv.w and 0 <= y < cv.h and cv.get(x, y)[3] == 0:
                    cv.px[y][x] = SHADOW


def canopy(cv, cx, cy, radius, seed, ramp=LEAF, blobs=9, outline=OUTLINE_LEAF):
    """Clumpy broadleaf canopy: blobs painted back-to-front, each shaded from the upper left."""
    r = Rng(seed)
    pts = [(cx, cy + radius * 0.15, radius * 0.62)]
    for i in range(blobs):
        a = (i / blobs) * math.tau + r.range(-0.3, 0.3)
        d = radius * r.range(0.45, 0.7)
        pts.append((cx + math.cos(a) * d, cy + math.sin(a) * d * 0.8, radius * r.range(0.34, 0.48)))
    pts.sort(key=lambda p: p[1])
    layer = Canvas(cv.w, cv.h)
    for (bx, by, br) in pts:
        for y in range(int(by - br) - 1, int(by + br) + 2):
            for x in range(int(bx - br) - 1, int(bx + br) + 2):
                dx, dy = (x + 0.5 - bx) / br, (y + 0.5 - by) / br
                d2 = dx * dx + dy * dy
                if d2 > 1.0:
                    continue
                lit = 0.5 + 0.55 * (-(dx * -0.55 + dy * -0.83))
                lit -= (y - (cy - radius)) / (radius * 2.6) * 0.35
                if d2 > 0.8 and (dx + dy) > 0.2:
                    lit -= 0.35
                lit += (hash2(x, y, seed) - 0.5) * 0.12
                layer.set(x, y, ramp_pick(ramp, lit, x, y))
    for _ in range(int(radius)):
        x, y = int(cx + r.range(-radius, radius * 0.4)), int(cy + r.range(-radius, 0))
        if layer.get(x, y)[3] and layer.get(x, y) in (ramp[-2], ramp[-3]):
            layer.set(x, y, ramp[-1])
    layer.outline(outline)
    cv.blit(layer, 0, 0)


def trunk(cv, cx, top, base, width, seed, ramp=BARK, birch=False):
    layer = Canvas(cv.w, cv.h)
    for y in range(top, base + 1):
        t = (y - top) / max(1, base - top)
        half = width / 2 + (t ** 3) * width * 0.9
        for x in range(int(cx - half), int(cx + half) + 1):
            u = (x + 0.5 - cx) / max(half, 1)
            lit = 0.55 - u * 0.45 + (hash2(x, y // 3, seed) - 0.5) * 0.2
            if not birch and abs(u) < 0.9 and hash2(x, y // 2, seed + 1) < 0.12:
                lit -= 0.4
            col = ramp_pick(ramp, lit, x, y)
            if birch and hash2(x // 3, y, seed + 2) < 0.13:
                col = hexc("2a2626")   # birch lenticels
            layer.set(x, y, col)
    layer.outline(P["out"])
    cv.blit(layer, 0, 0)


def broad_tree(seed, w=80, h=96, ramp=LEAF):
    cv = Canvas(w, h)
    cx = w // 2
    shadow(cv, cx + 4, h - 7, w * 0.36, 7)
    trunk(cv, cx, int(h * 0.5), h - 6, 9, seed)
    canopy(cv, cx, int(h * 0.36), w * 0.42, seed, ramp=ramp)
    return cv


def birch(seed, w=52, h=92):
    cv = Canvas(w, h)
    cx = w // 2
    shadow(cv, cx + 3, h - 6, w * 0.3, 5)
    trunk(cv, cx, int(h * 0.3), h - 5, 5, seed, ramp=BIRCH_BARK, birch=True)
    canopy(cv, cx, int(h * 0.3), w * 0.4, seed, ramp=BIRCH_LEAF, blobs=7)
    return cv


def pine(seed, w=48, h=100):
    """Spruce-like conifer: stacked drooping tiers, dark and cool."""
    cv = Canvas(w, h)
    cx = w // 2
    shadow(cv, cx + 3, h - 6, w * 0.3, 5)
    trunk(cv, cx, 20, h - 5, 5, seed)
    tiers = 6
    layer = Canvas(w, h)
    for i in range(tiers):
        ty = 6 + i * (h - 32) / tiers
        half = 4 + i * (w * 0.44 - 4) / (tiers - 1)
        for y in range(int(ty), int(ty + 15)):
            f = (y - ty) / 15
            span = half * (0.25 + 0.75 * f)
            droop = int(f * f * 4)
            for x in range(int(cx - span), int(cx + span) + 1):
                u = (x - cx) / max(span, 1)
                if f > 0.75 and abs(u) > 0.85 and hash2(x, y, seed) < 0.5:
                    continue
                lit = 0.62 - u * 0.4 - f * 0.25 + (hash2(x, y, seed) - 0.5) * 0.2
                layer.set(x, y + droop * (1 if abs(u) > 0.6 else 0), ramp_pick(CONIFER, lit, x, y))
    for y in range(2, 8):   # pointed top
        for x in range(cx - (y - 2) // 2, cx + (y - 2) // 2 + 1):
            layer.set(x, y, ramp_pick(CONIFER, 0.7 - (x - cx) * 0.2, x, y))
    layer.outline(hexc("0d1d16"))
    cv.blit(layer, 0, 0)
    return cv


def bush(seed, w=30, h=24, berries=None):
    cv = Canvas(w, h)
    shadow(cv, w // 2 + 2, h - 4, w * 0.4, 3)
    canopy(cv, w // 2, h // 2 - 1, w * 0.42, seed, blobs=5)
    if berries:
        r = Rng(seed + 9)
        placed = 0
        while placed < 9:
            x, y = r.int(4, w - 5), r.int(3, h - 8)
            if cv.get(x, y)[3] == 255 and cv.get(x, y) not in (OUTLINE_LEAF,):
                cv.set(x, y, berries[0])
                cv.set(x - 1, y, berries[1])
                if placed % 3 == 0:
                    cv.set(x, y - 1, hexc("ffffff", 200))
                placed += 1
    return cv


def fern(seed, w=26, h=20):
    cv = Canvas(w, h)
    cx, by = w // 2, h - 3
    shadow(cv, cx + 1, by + 1, 9, 2)
    r = Rng(seed)
    ramp = [P["g1"], P["g2"], P["g3"], P["g4"]]
    for i in range(7):
        a = math.pi + (i + 0.5) * math.pi / 7 + r.range(-0.1, 0.1)
        length = r.range(8, 11)
        for s in range(int(length)):
            t = s / length
            x = cx + math.cos(a) * s * 1.1
            y = by + math.sin(a) * s * 0.9 + (t * t) * 5
            col = ramp[min(3, 1 + int((1 - t) * 2 + (1 if a < math.pi * 1.5 else 0)))]
            cv.set(int(x), int(y), col)
            if s % 2 == 0 and s > 1:
                cv.set(int(x), int(y) - 1, ramp[2 if t < 0.6 else 1])
                cv.set(int(x) + (1 if math.cos(a) > 0 else -1), int(y) + 1, ramp[1])
    cv.outline(OUTLINE_LEAF)
    return cv


def reeds(seed, w=16, h=24):
    """Cattails at the shore: thin stalks with brown heads."""
    cv = Canvas(w, h)
    r = Rng(seed)
    for i in range(5):
        x = 2 + i * 3 + r.int(-1, 1)
        top = r.int(2, 9)
        for y in range(top, h - 2):
            cv.set(x, y, P["g3"] if (y + i) % 5 else P["g2"])
        if i % 2 == 0:
            for y in range(top, top + 4):
                cv.set(x, y, hexc("6a3e22"))
                cv.set(x + 1, y, hexc("50301c"))
            cv.set(x, top - 1, P["g4"])
        else:   # leaf blade bending out
            for k in range(6):
                cv.set(x + (k // 2) * (1 if i % 4 == 1 else -1), top + 6 + k, P["g4"])
    cv.outline(OUTLINE_LEAF)
    return cv


def lily_pads(seed):
    cv = Canvas(18, 10)
    r = Rng(seed)
    for (cx, cy, rad) in ((5, 5, 3.6), (12, 4, 2.8), (11, 8, 2.2)):
        for y in range(10):
            for x in range(18):
                dx, dy = x + 0.5 - cx, (y + 0.5 - cy) * 1.5
                d = math.hypot(dx, dy)
                ang = math.atan2(dy, dx)
                if d <= rad and not (0.1 < ang < 0.7):   # notch
                    cv.set(x, y, P["g3"] if dx + dy < 0 else P["g2"])
    cv.set(5, 3, P["fl_w"])
    cv.set(6, 3, P["fl_p"])
    cv.set(5, 2, P["fl_w"])
    cv.outline(hexc("163a2a"))
    return cv


def mushrooms(seed):
    """A little cluster of red caps with white dots and one brown cap."""
    cv = Canvas(14, 12)
    shadow(cv, 7, 10, 6, 1.5)
    red = [hexc("6e1a14"), hexc("a02a1e"), hexc("cf4630"), hexc("e8735a")]
    brown = [hexc("4a2e1c"), hexc("7a5034"), hexc("a8774c"), hexc("c99a6a")]
    for (cx, cy, rr, ramp_) in ((4, 6, 3.2, red), (9, 7, 2.6, brown), (11, 4, 2.0, red)):
        for y in range(int(cy), 11):   # stem
            cv.set(int(cx), y, hexc("eae0cc"))
            cv.set(int(cx) - 1, y, hexc("cfc2a8"))
        for y in range(12):
            for x in range(14):
                dx, dy = (x + 0.5 - cx) / rr, (y + 0.5 - cy) / (rr * 0.75)
                if dx * dx + dy * dy <= 1 and y <= cy:
                    cv.set(x, y, ramp_pick(ramp_, 0.75 - dx * 0.3 - dy * 0.2, x, y))
        if ramp_ is red:
            cv.set(int(cx) - 1, int(cy) - 2, hexc("faf4ea"))
            cv.set(int(cx) + 1, int(cy) - 1, hexc("faf4ea"))
    cv.outline(P["out"])
    return cv


def rock(seed, w=20, h=16, big=False):
    shapes = []
    r = Rng(seed)
    cx, cy = w / 2, h / 2 + 1
    shapes.append(Ellipse(cx, cy, w * 0.44, h * 0.4, STONE, 0))
    for i in range(2 if not big else 3):
        shapes.append(Ellipse(cx + r.range(-w * 0.2, w * 0.2), cy - r.range(0, h * 0.15), w * r.range(0.2, 0.3),
                              h * r.range(0.25, 0.35), STONE, 1 + i))
    cv = render_shapes(w, h, shapes, P["out"], inner_lines=False)
    for x in range(w):
        for y in range(h):
            if cv.get(x, y)[3] and cv.get(x, y) != P["out"] and cv.get(x, y - 1) == P["out"] and hash2(x, y, seed) < 0.4:
                cv.set(x, y, P["g3"])
    out = Canvas(w, h + 2)
    shadow(out, w / 2 + 2, h - 1, w * 0.45, 2.5)
    out.blit(cv, 0, 0)
    return out


def log(seed, w=40, h=16):
    cv = Canvas(w, h)
    shadow(cv, w / 2 + 2, h - 3, w * 0.45, 3)
    for y in range(4, h - 4):
        for x in range(3, w - 5):
            v = (y - 4) / (h - 8)
            lit = 0.75 - v * 0.6 + (hash2(x // 3, y, seed) - 0.5) * 0.2
            cv.set(x, y, ramp_pick(BARK, lit, x, y))
    for y in range(4, h - 4):
        for x in range(w - 6, w - 2):
            cv.set(x, y, hexc("c79a62") if (x + y) % 3 else hexc("a57a48"))
    for x in range(6, w - 8, 5):
        cv.set(x, 6, P["g3"])
    cv.outline(P["out"])
    return cv


def stump(seed):
    cv = Canvas(20, 16)
    shadow(cv, 11, 13, 8, 2.5)
    for y in range(6, 13):
        for x in range(4, 16):
            u = (x + 0.5 - 10) / 6
            cv.set(x, y, ramp_pick(BARK, 0.6 - u * 0.4, x, y))
    for y in range(3, 8):   # cut top with rings
        for x in range(4, 16):
            dx, dy = (x + 0.5 - 10) / 6, (y + 0.5 - 5.5) / 2.6
            d = math.hypot(dx, dy)
            if d <= 1:
                cv.set(x, y, hexc("a57a48") if int(d * 4) % 2 else hexc("d0a46c"))
    cv.outline(P["out"])
    return cv


def flowers(seed):
    cv = Canvas(12, 10)
    r = Rng(seed)
    for i in range(4):
        x, y = r.int(1, 9), r.int(3, 7)
        cv.set(x, y + 1, P["g2"])
        cv.set(x, y + 2, P["g2"])
        col = [P["fl_w"], P["fl_y"], P["fl_p"], P["fl_b"]][(seed + i) % 4]
        cv.set(x, y, col)
        cv.set(x - 1, y, darken(col, 0.2))
    return cv


def tall_grass(seed):
    cv = Canvas(14, 12)
    r = Rng(seed)
    for i in range(6):
        x = r.int(1, 12)
        hgt = r.int(5, 9)
        for k in range(hgt):
            cv.set(x + (1 if k > hgt * 0.7 else 0), 11 - k, P["gr4"] if k > hgt / 2 else P["gr2"])
    cv.outline((30, 70, 40, 180))
    return cv


def branch():
    """A fallen branch to pick up (fuel and crafting)."""
    cv = Canvas(16, 9)
    shadow(cv, 8, 7, 7, 1.4)
    pts = [(2, 6), (6, 5), (10, 4), (14, 3)]
    for (x, y) in pts:
        for dx in range(4):
            cv.set(x + dx, y, P["b3"])
            cv.set(x + dx, y + 1, P["b2"])
    for k in range(3):   # twig
        cv.set(8 + k, 3 - k, P["b3"])
    cv.set(11, 0, P["g4"])
    cv.set(12, 1, P["g3"])
    cv.outline(P["out"])
    return cv


# ---------------------------------------------------------------- camp

def campfire_base():
    """Ring of stones around crossed logs (unlit); flames are a separate animated sheet."""
    w, h = 30, 20
    cv = Canvas(w, h)
    shadow(cv, 15, 15, 13, 3.5)
    # ash bed
    for y in range(6, 17):
        for x in range(4, 26):
            if ((x + 0.5 - 15) / 10) ** 2 + ((y + 0.5 - 11.5) / 4.6) ** 2 <= 1:
                cv.set(x, y, hexc("3a3430") if hash2(x, y, 4) < 0.7 else hexc("55504a"))
    # crossed logs
    for k in range(-6, 7):
        cv.set(15 + k, 11 - k // 3, P["b2"])
        cv.set(15 + k, 10 - k // 3, P["b3"])
        cv.set(15 + k, 11 + k // 3, P["b1"])
        cv.set(15 + k, 12 + k // 3, P["b2"])
    for (x, y) in ((9, 9), (21, 9), (9, 13), (21, 13)):
        cv.set(x, y, hexc("c79a62"))
    stones = Canvas(w, h)
    for i in range(12):
        a = i / 12 * math.tau
        sx, sy = 15 + math.cos(a) * 11.5, 11.5 + math.sin(a) * 5.0
        for y in range(int(sy - 3), int(sy + 3)):
            for x in range(int(sx - 3), int(sx + 3)):
                dx, dy = (x + 0.5 - sx) / 2.4, (y + 0.5 - sy) / 1.9
                if dx * dx + dy * dy <= 1:
                    stones.set(x, y, ramp_pick(STONE, 0.62 - dx * 0.25 - dy * 0.35 + (i % 3) * 0.06, x, y))
    stones.outline(P["out"])
    cv.blit(stones, 0, 0)
    return cv


def flame_frame(i, size=1.0):
    """Flame tongues with a bright core: 4 frames of a loop (frame i). Each pixel keeps the hottest
    value of the overlapping tongues, then maps it onto the fire ramp."""
    w, h = 16, 22
    ramp = [hexc("8a1f12"), hexc("c83c16"), hexc("ef7a1e"), hexc("f9b434"), hexc("ffe68a"), hexc("fffbe0")]
    tongues = [(8, 0.0, 1.0), (5, 1.3, 0.72), (11, 2.6, 0.78), (7, 3.9, 0.55), (10, 5.1, 0.5)]
    base = h - 2
    heat = [[-1.0] * w for _ in range(h)]
    for (tx, ph, hscale) in tongues:
        flick = 0.82 + 0.18 * math.sin(ph + i * math.pi / 2)
        th = (h - 4) * hscale * flick * size
        sway = math.sin(ph * 1.7 + i * math.pi / 2) * 1.4
        for y in range(max(0, int(base - th)), base + 1):
            f = min(1.0, (base - y) / max(th, 1))   # 0 at base, 1 at tip
            half = (3.4 if hscale > 0.9 else 2.4) * (1 - f) ** 0.8 * size + 0.3
            cxp = tx + sway * f
            for x in range(max(0, int(cxp - half - 1)), min(w, int(cxp + half + 2))):
                u = abs(x + 0.5 - cxp) / max(half, 0.4)
                if u > 1:
                    continue
                heat[y][x] = max(heat[y][x], (1 - f) * 0.85 + (1 - u) * 0.45 - 0.15)
    cv = Canvas(w, h)
    for y in range(h):
        for x in range(w):
            if heat[y][x] >= 0:
                cv.set(x, y, ramp_pick(ramp, heat[y][x], x, y))
    return cv


def flame_sheet(size=1.0):
    sheet = Canvas(16 * 4, 22)
    for i in range(4):
        sheet.blit(flame_frame(i, size), i * 16, 0)
    return sheet


def bedroll():
    """Sleeping bag laid out on the grass, head to the west: pillow, quilted green bag with
    vertical baffles, the top folded back to show the red lining, and a little side thickness."""
    w, h = 34, 18
    cv = Canvas(w, h)
    shadow(cv, 18, h - 4, 15, 2.5)
    bag = [hexc("22402f"), hexc("2f5a40"), hexc("3f7550"), hexc("5a9468"), hexc("7cb184")]
    x0, x1, y0, y1 = 9, w - 2, 4, h - 5
    for y in range(y0, y1 + 1):
        for x in range(x0, x1):
            if x >= x1 - 2 and (y == y0 or y == y1):
                continue   # rounded foot
            lit = 0.66 - (y - y0) / (y1 - y0) * 0.25 - (0.3 if (x - x0) % 6 == 5 else 0.0)
            if y >= y1 - 1:
                lit -= 0.3   # side thickness
            cv.set(x, y, ramp_pick(bag, lit, x, y))
    for y in range(y0, y1 - 1):   # folded-back top: red lining
        for x in range(x0, x0 + 6):
            cv.set(x, y, hexc("c9644a") if (x + y) % 4 else hexc("a84a36"))
        cv.set(x0 + 6, y, hexc("7a2e22"))
    for y in range(y0 + 1, y1 - 1):   # pillow
        for x in range(2, x0 + 1):
            cv.set(x, y, hexc("f2eadb") if y < y1 - 2 else hexc("cfc2a8"))
    cv.set(5, y0 + 3, hexc("d8ccb4"))
    cv.outline(P["out"])
    return cv


def crate():
    cv = Canvas(18, 18)
    shadow(cv, 10, 15, 8, 2)
    for y in range(3, 15):
        for x in range(2, 16):
            top = y < 7
            col = hexc("c4945a") if top else (hexc("9c6e3e") if x > 3 else hexc("7a5230"))
            if (y == 7) or (not top and (x == 2 or x == 15 or x == 8)):
                col = hexc("5e3e22")
            cv.set(x, y, col)
    cv.outline(P["out"])
    return cv


def notice_board():
    """The old caretaker's board at camp: two posts, a weathered plank roof and pinned notes."""
    w, h = 26, 30
    cv = Canvas(w, h)
    shadow(cv, 14, h - 3, 10, 2.5)
    for y in range(6, h - 3):
        for x in (4, 5, 20, 21):
            cv.set(x, y, P["b3"] if x in (4, 20) else P["b2"])
    for y in range(8, 20):
        for x in range(3, 23):
            cv.set(x, y, ramp_pick([P["pl1"], P["pl2"], P["pl3"]], 0.6 - (y - 8) / 30 + hash2(x // 6, y // 3, 2) * 0.1, x, y))
    for (nx, ny, col) in ((6, 10, hexc("eae0cc")), (13, 11, hexc("f2d45c")), (17, 9, hexc("eae0cc"))):
        for y in range(ny, ny + 6):
            for x in range(nx, nx + 4):
                cv.set(x, y, col if y < ny + 5 else darken(col, 0.2))
        cv.set(nx + 1, ny, hexc("c83c16"))
    for x in range(1, 25):   # roof
        cv.set(x, 5, P["b1"])
        cv.set(x, 6, P["b2"])
    cv.outline(P["out"])
    return cv


def lantern_post(lit=False):
    """One of the five old lanterns around the lake: a crooked post with a hanging lantern."""
    w, h = 18, 40
    cv = Canvas(w, h)
    shadow(cv, 9, h - 3, 6, 2)
    for y in range(6, h - 3):
        cv.set(7, y, P["b3"])
        cv.set(8, y, P["b2"])
    for x in range(7, 15):   # arm
        cv.set(x, 6, P["b2"])
        cv.set(x, 7, P["b1"])
    cv.set(13, 8, P["s1"])
    glass = [hexc("fff4c0"), hexc("ffd66a"), hexc("f2a03a")] if lit else [hexc("4a5a5e"), hexc("3a4648"), hexc("2a3234")]
    for y in range(10, 17):   # lantern body
        for x in range(11, 16):
            edge = x in (11, 15) or y in (10, 16)
            cv.set(x, y, hexc("2a2622") if edge else glass[0 if (x == 13 and y in (12, 13)) else (1 if y < 14 else 2)])
    cv.set(12, 9, hexc("2a2622"))
    cv.set(13, 9, hexc("2a2622"))
    cv.set(14, 9, hexc("2a2622"))
    cv.outline(P["out"])
    return cv


def tent():
    w, h = 44, 38
    cv = Canvas(w, h)
    shadow(cv, 24, h - 6, 20, 5)
    canvas_r = [hexc("7a3a22"), hexc("a54e2c"), hexc("c8683a"), hexc("e08a52"), hexc("f0b07a")]
    for y in range(6, h - 6):
        t = (y - 6) / (h - 12)
        half = 4 + t * 17
        for x in range(int(22 - half), int(22 + half) + 1):
            u = (x - 22) / max(half, 1)
            lit = 0.8 - (u + 1) * 0.35
            cv.set(x, y, ramp_pick(canvas_r, lit, x, y))
    for y in range(18, h - 6):
        t = (y - 18) / (h - 24)
        half = 1 + t * 5
        for x in range(int(22 - half), int(22 + half) + 1):
            cv.set(x, y, hexc("2a1a14"))
    for y in range(4, h - 6):
        cv.set(22, y, hexc("6b4a2e"))
    cv.outline(P["out"])
    return cv


# ---------------------------------------------------------------- campers (hand-pixelled)

def camper_palette(variant):
    base = {"o": P["out"], "s": hexc("eab48c"), "S": hexc("c28860"), "w": hexc("1a1c22"),
            "n": hexc("3f4a66"), "N": hexc("2e364d"), "e": hexc("4a2e1c"), "b": hexc("4a3020"),
            "p": hexc("8a6a3a"), "P": hexc("5e4626"), ".": None}
    if variant == 0:   # oatmeal knit beanie with a red pompom, red flannel, brown hair
        base.update({"h": hexc("e8dcc0"), "H": hexc("b8a47e"), "t": hexc("c83c2a"),
                     "r": hexc("6a3e22"), "R": hexc("4a2814"), "k": hexc("b8402e"), "K": hexc("82281c"),
                     "c": hexc("e6d2b0")})
    else:              # teal beanie, green flannel, dark hair, darker skin
        base.update({"h": hexc("3a9a96"), "H": hexc("246a68"), "t": hexc("f2e8d8"),
                     "r": hexc("2a1e1a"), "R": hexc("1a1210"), "k": hexc("4a7a3a"), "K": hexc("2e5426"),
                     "c": hexc("e8dcc0"), "s": hexc("b97e56"), "S": hexc("8e5a3a"),
                     "n": hexc("6a5a48"), "N": hexc("4c3e30")})
    return base


CAMP_DOWN = [
    ".......oo.......",
    "......otto......",
    ".....ohhhho.....",
    "....ohhhhhho....",
    "...ohhhhhhhho...",
    "...oHHHHHHHHo...",
    "...orssssssro...",
    "...osswsswsso...",
    "...orSssssSro...",
    "....oSSSSSSo....",
    "...okkkckkkko...",
    "..okkkkckkkkko..",
    ".osKkkkckkkkKso.",
    ".osKkkkkkkkkKso.",
    ".oSoKkkkkkkKoSo.",
    "...oKKbbbbKKo...",
    "...onnnnnnnno...",
]
CAMP_UP = [
    ".......oo.......",
    "......otto......",
    ".....ohhhho.....",
    "....ohhhhhho....",
    "...ohhhhhhhho...",
    "...oHHHHHHHHo...",
    "...orrrrrrrro...",
    "...orRrrrrRro...",
    "...orRRRRRRro...",
    "....oSSSSSSo....",
    "...okppppppko...",
    "..okpppppppPko..",
    ".osKpPPPPPPPKso.",
    ".osKpppppppPKso.",
    ".oSoKPPPPPPKoSo.",
    "...oKKbbbbKKo...",
    "...onnnnnnnno...",
]
CAMP_SIDE = [
    "........oo......",
    ".......otto.....",
    ".....ohhhhho....",
    "....ohhhhhhho...",
    "....ohhhhhhho...",
    "....oHHHHHHHo...",
    "....orrsssso....",
    "....orrsswso....",
    "....orrSsssSo...",
    ".....oSSSSo.....",
    "....oppkkkko....",
    "...opppkkkkko...",
    "...oPppkkkkko...",
    "...oPppkkkKko...",
    "...oPPpkkkKso...",
    "....oKbbbbKo....",
    "....onnnnnno....",
]


def flannel(cv, pal):
    """Check pattern on the shirt: a lighter thread every 4th column and row."""
    for y in range(cv.h):
        for x in range(cv.w):
            c = cv.get(x, y)
            if c == pal["k"] and (x % 4 == 1 or y % 4 == 2):
                cv.set(x, y, pal["K"] if (x + y) % 2 else mix(pal["k"], pal["c"], 0.3))


def camper_frame(rows, legs, pal, drop=0):
    cv = Canvas(16, 24)
    shadow(cv, 8, 22, 5, 1.6)
    for y, row in enumerate(rows):
        assert len(row) == 16, (y, row, len(row))
        for x, ch in enumerate(row):
            col = pal[ch]
            if col:
                cv.set(x, y + drop, col)
    for (x0, lift, lean) in legs:
        bottom = 22 - lift
        for y in range(17 + drop, bottom + 1):
            xx = x0 + (lean if y > 19 else 0)
            for dx in range(3):
                boot = y >= bottom - 1
                col = pal["e"] if boot else (pal["N"] if dx == 2 else pal["n"])
                cv.set(xx + dx, y, col)
    flannel(cv, pal)
    cv.outline(P["out"])
    return cv


def camper_sit(rows, pal, facing):
    """Sitting on the ground (by the fire): body lowered 4 px, legs folded forward."""
    cv = Canvas(16, 24)
    shadow(cv, 8, 22, 6, 1.6)
    for y, row in enumerate(rows[:16]):
        for x, ch in enumerate(row):
            col = pal[ch]
            if col:
                cv.set(x, y + 5, col)
    if facing == "side":
        for x in range(7, 14):   # legs stretched forward
            cv.set(x, 20, pal["n"])
            cv.set(x, 21, pal["N"])
        cv.set(14, 19, pal["e"])
        cv.set(14, 20, pal["e"])
        cv.set(14, 21, pal["e"])
    elif facing == "down":
        for x in range(3, 13):   # crossed legs
            cv.set(x, 20, pal["n"] if x % 5 else pal["N"])
            cv.set(x, 21, pal["N"])
        cv.set(3, 21, pal["e"])
        cv.set(12, 21, pal["e"])
    else:
        for x in range(4, 12):
            cv.set(x, 21, pal["n"])
    flannel(cv, pal)
    cv.outline(P["out"])
    return cv


MERCHANT_DOWN = [
    "................",
    "................",
    ".....oooooo.....",
    "....ohhhhhho....",
    "....ohhhhhho....",
    "..ohhHHHHHHhho..",
    "...orssssssro...",
    "...osswsswsso...",
    "...oggssssggo...",
    "....ogggggggo...",
    "...okkkgggkko...",
    "..okkkkgkkkkko..",
    ".osKkkkkkkkkKso.",
    ".osKkkkkkkkkKso.",
    ".oSoKkkkkkkKoSo.",
    "...oKKbbbbKKo...",
    "...onnnnnnnno...",
]


def merchant_sheet():
    """The travelling merchant: 2 idle frames (a slow breath) facing down."""
    pal = camper_palette(0)
    pal.update({"h": hexc("6a4a2a"), "H": hexc("4a3018"), "r": hexc("b8b4ac"), "g": hexc("d8d4cc"),
                "k": hexc("3a6a4a"), "K": hexc("264a32"), "n": hexc("5a4a3a"), "N": hexc("40342a")})
    sheet = Canvas(32, 24)
    for i in range(2):
        rows = MERCHANT_DOWN if i == 0 else ["................"] + MERCHANT_DOWN[:-1]
        fr = camper_frame(rows if i == 0 else MERCHANT_DOWN, [(4, 0, 0), (9, 0, 0)], pal, drop=0 if i == 0 else 1)
        sheet.blit(fr, i * 16, 0)
    return sheet


def camper_sheet(variant):
    """4 columns x 4 rows: walk down, walk up, walk side-right; row 3 = sit down / up / side."""
    pal = camper_palette(variant)
    sheet = Canvas(16 * 4, 24 * 4)
    fl = [(4, 0, 0), (9, 0, 0)]
    frames_front = [fl, [(4, 1, 0), (9, 0, 0)], fl, [(4, 0, 0), (9, 1, 0)]]
    frames_side = [[(6, 0, 0), (7, 0, 0)], [(5, 0, -1), (8, 1, 1)], [(6, 0, 0), (7, 0, 0)], [(8, 0, 1), (5, 1, -1)]]
    for i in range(4):
        sheet.blit(camper_frame(CAMP_DOWN, frames_front[i], pal), i * 16, 0)
        sheet.blit(camper_frame(CAMP_UP, frames_front[i], pal), i * 16, 24)
        sheet.blit(camper_frame(CAMP_SIDE, frames_side[i], pal), i * 16, 48)
    sheet.blit(camper_sit(CAMP_DOWN, pal, "down"), 0, 72)
    sheet.blit(camper_sit(CAMP_UP, pal, "up"), 16, 72)
    sheet.blit(camper_sit(CAMP_SIDE, pal, "side"), 32, 72)
    return sheet


# ---------------------------------------------------------------- icon

def app_icon():
    """512 px app icon: campfire under a lantern on a dusk-blue ground (scaled pixel art)."""
    small = Canvas(32, 32)
    for y in range(32):
        for x in range(32):
            small.set(x, y, mix(hexc("1e2a44"), hexc("3a3050"), y / 31))
    for (sx, sy) in ((5, 4), (24, 6), (14, 3), (28, 12), (3, 11)):
        small.set(sx, sy, hexc("f6e6b0"))
    base = campfire_base()
    fl = flame_frame(1)
    small.blit(sub(base, 0, 4, 30, 16), 1, 15)
    small.blit(fl, 8, 4)
    big = Canvas(512, 512)
    for y in range(512):
        for x in range(512):
            big.px[y][x] = small.px[y * 32 // 512][x * 32 // 512]
    return big


def sub(cv, x, y, w, h):
    out = Canvas(w, h)
    for yy in range(h):
        for xx in range(w):
            out.px[yy][xx] = cv.get(x + xx, y + yy)
    return out


def scaled(cv, size):
    out = Canvas(size, size)
    for y in range(size):
        for x in range(size):
            out.px[y][x] = cv.px[y * cv.h // size][x * cv.w // size]
    return out


# ---------------------------------------------------------------- main

def assets():
    a = {
        "tiles.png": tiles_atlas(),
        "pine_a.png": pine(11), "pine_b.png": pine(12, w=42, h=88),
        "oak_a.png": broad_tree(21), "oak_b.png": broad_tree(22, w=72, h=88),
        "birch.png": birch(31), "autumn.png": broad_tree(41, w=72, h=88, ramp=AUTUMN),
        "bush.png": bush(51), "berry_bush.png": bush(52, berries=(hexc("c0263a"), hexc("8a1828"))),
        "fern.png": fern(61), "reeds.png": reeds(62), "lily_pads.png": lily_pads(63),
        "mushrooms.png": mushrooms(64), "rock_small.png": rock(71), "rock_big.png": rock(72, w=34, h=24, big=True),
        "log.png": log(81), "stump.png": stump(82), "flowers.png": flowers(83), "tall_grass.png": tall_grass(84),
        "branch.png": branch(),
        "campfire.png": campfire_base(), "flames.png": flame_sheet(), "flames_small.png": flame_sheet(0.5),
        "bedroll.png": bedroll(), "crate.png": crate(), "notice_board.png": notice_board(),
        "lantern_post.png": lantern_post(False), "lantern_post_lit.png": lantern_post(True),
        "tent.png": tent(),
        "camper_a.png": camper_sheet(0), "camper_b.png": camper_sheet(1),
    }
    a["icon_branch.png"] = items_art.fit_icon(a["branch.png"])
    a.update(items_art.assets(bush, a["tent.png"]))
    a.update(events_art.assets())
    a.update(world2_art.assets())
    a.update(animals_art.assets())
    a["merchant.png"] = merchant_sheet()
    return a


def main():
    preview = "--preview" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    if preview:
        os.makedirs(PREVIEW, exist_ok=True)
    for name, cv in assets().items():
        cv.save(os.path.join(OUT, name))
        if preview:
            cv.save(os.path.join(PREVIEW, name), scale=4)
    icon = app_icon()
    icons = os.path.join(ROOT, "assets", "interface", "icons")
    os.makedirs(icons, exist_ok=True)
    icon.save(os.path.join(icons, "icon_512.png"))
    scaled(icon, 180).save(os.path.join(icons, "icon_180.png"))
    scaled(icon, 144).save(os.path.join(icons, "icon_144.png"))
    scaled(icon, 128).save(os.path.join(icons, "icon.png"))
    print("OK: wrote art to %s" % os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
