"""Art for the mini-games and events: marshmallows, star shards, firewood, the chopping block, the
travelling merchant's canoe, and the things the merchant trades (camp lantern, flower pot, wind
chime, derby trophies, shiny lure, fine line). Same toolkit and light as the rest."""
import math

from items_art import OUT, STONE, WOOD, BARK, blob, fit_icon, line, ramp, shadow, stick
from pixelart import Canvas, hash2, hexc, mix, ramp_pick

MALLOW = {"raw": ramp("d8d0c4", "ece6dc", "faf8f2", "ffffff"), "golden": ramp("9a5a1c", "c8822e", "e8aa52", "f8d488"),
          "toasted": ramp("5a3014", "7e4618", "a0622a", "c0844a"), "charred": ramp("141010", "241c18", "3a2e26", "584638")}


def mallow_icon(kind):
    cv = Canvas(16, 16)
    stick(cv, 0, 15, 8, 7)
    blob(cv, 10.5, 5.5, 4.2, 3.6, MALLOW[kind])
    for x in range(8, 14):   # the soft white inside showing at the bitten-free end
        if kind != "raw":
            cv.set(x, 2, mix(MALLOW[kind][3], hexc("ffffff"), 0.3))
    if kind == "charred":
        cv.set(11, 5, hexc("e86a2a"))
        cv.set(9, 7, hexc("f2a03a"))
    cv.outline(OUT)
    return cv


def icon_marshmallow():
    """A little bag of marshmallows."""
    cv = Canvas(16, 16)
    for y in range(3, 15):
        for x in range(3, 13):
            cv.set(x, y, (220, 232, 240, 170) if (x + y) % 7 else (250, 252, 255, 220))
    for (bx, by) in ((5, 9), (9, 10), (7, 6), (6, 12), (10, 13)):
        for y in range(by - 1, by + 2):
            for x in range(bx - 1, bx + 2):
                cv.set(x, y, hexc("fbf8f2") if (x + y) % 3 else hexc("e6ded2"))
    for x in range(5, 11):
        cv.set(x, 3, hexc("c8382a"))
    cv.outline(OUT)
    return cv


def star_shard():
    cv = Canvas(16, 16)
    pal = ramp("6a8ac8", "a8c8f0", "e6f2ff", "ffffff")
    for y in range(16):
        for x in range(16):
            dx, dy = abs(x + 0.5 - 8), abs(y + 0.5 - 8)
            if dx * 0.35 + dy * 1.0 <= 3.2 or dx * 1.0 + dy * 0.35 <= 3.2:
                cv.set(x, y, ramp_pick(pal, 1.0 - (dx + dy) / 7.0, x, y))
    cv.set(8, 8, hexc("fff6c8"))
    cv.outline(hexc("2a3050"))
    return cv


def icon_firewood():
    cv = Canvas(16, 16)
    for i, (x0, y0) in enumerate(((2, 9), (7, 9), (4, 4), (9, 4))):
        for y in range(y0, y0 + 5):
            for x in range(x0, x0 + 5):
                d = math.hypot(x + 0.5 - x0 - 2.5, y + 0.5 - y0 - 2.5)
                if (x - x0) + (y - y0) >= 1:   # split quarter: one flat side
                    cv.set(x, y, hexc("d0a46c") if int(d * 1.5) % 2 == 0 else hexc("a57a48"))
        cv.set(x0, y0 + 4, BARK[2])
        cv.set(x0 + 1, y0 + 4, BARK[2])
    cv.outline(OUT)
    return cv


def chopping_block():
    """A wide stump with an axe stuck in it, for splitting firewood at camp."""
    cv = Canvas(22, 24)
    shadow(cv, 12, 21, 9, 2.5)
    for y in range(13, 21):
        for x in range(4, 18):
            cv.set(x, y, ramp_pick(BARK, 0.62 - (x - 4) * 0.04, x, y))
    for y in range(10, 15):
        for x in range(4, 18):
            dx, dy = (x + 0.5 - 11) / 7, (y + 0.5 - 12.5) / 2.8
            d = math.hypot(dx, dy)
            if d <= 1:
                cv.set(x, y, hexc("a57a48") if int(d * 4) % 2 else hexc("d0a46c"))
    line(cv, 13, 11, 18, 2, hexc("b07a46"))
    line(cv, 14, 11, 19, 2, hexc("6e4528"))
    blob(cv, 12, 11, 2.6, 1.8, STONE)
    cv.outline(OUT)
    return cv


def canoe():
    w, h = 46, 16
    cv = Canvas(w, h)
    hull = ramp("4a1c10", "7a2e18", "a8442a", "c8603c")
    for y in range(3, 13):
        for x in range(2, w - 2):
            t = abs(x + 0.5 - w / 2) / (w / 2 - 2)
            half = 5.0 * math.sqrt(max(0.0, 1 - t ** 2.4))
            if abs(y + 0.5 - 8) <= half:
                inner = abs(y + 0.5 - 8) <= half - 1.6 and t < 0.86
                col = ramp_pick(WOOD, 0.7 - (y - 3) * 0.04, x, y) if inner else ramp_pick(hull, 0.75 - (y - 3) * 0.06, x, y)
                if inner and x % 8 == 0:
                    col = WOOD[1]   # ribs
                cv.set(x, y, col)
    line(cv, 26, 2, 36, 13, hexc("8f5e36"))   # paddle
    blob(cv, 36, 13, 2.0, 1.3, WOOD)
    cv.outline(OUT)
    return cv


def camp_lantern():
    """A lantern hanging from a shepherd's hook: a light you can put anywhere."""
    cv = Canvas(16, 32)
    shadow(cv, 8, 29, 4, 1.5)
    for y in range(6, 29):
        cv.set(5, y, hexc("3a3836"))
    for (x, y) in ((6, 5), (7, 4), (8, 4), (9, 5), (10, 6)):
        cv.set(x, y, hexc("3a3836"))
    cv.set(10, 7, hexc("3a3836"))
    for y in range(9, 16):
        for x in range(8, 13):
            edge = x in (8, 12) or y in (9, 15)
            cv.set(x, y, hexc("2a2622") if edge else (hexc("fff4c0") if y < 12 else hexc("f2a03a")))
    cv.set(10, 8, hexc("2a2622"))
    cv.outline(OUT)
    return cv


def flower_pot():
    cv = Canvas(14, 18)
    shadow(cv, 7, 16, 5, 1.5)
    clay = ramp("6a2e18", "9a4a28", "c06a3a", "d88a54")
    for y in range(10, 16):
        half = 4 - (y - 10) * 0.3
        for x in range(int(7 - half), int(7 + half) + 1):
            cv.set(x, y, ramp_pick(clay, 0.75 - (x - 3) * 0.06, x, y))
    for x in range(2, 12):
        cv.set(x, 9, clay[3])
    for (fx, fy, col) in ((4, 4, "d97aa0"), (8, 2, "f2d45c"), (10, 5, "eeeef4"), (6, 6, "8fa8e8")):
        line(cv, fx, fy + 1, 7, 9, hexc("3b7340"))
        cv.set(fx, fy, hexc(col))
        cv.set(fx + 1, fy, hexc(col))
        cv.set(fx, fy - 1, hexc(col))
    cv.outline(OUT)
    return cv


def wind_chime():
    cv = Canvas(16, 32)
    shadow(cv, 6, 29, 4, 1.5)
    for y in range(4, 29):
        cv.set(5, y, BARK[3])
        cv.set(6, y, BARK[2])
    for x in range(5, 14):
        cv.set(x, 4, BARK[2])
    for i, x in enumerate((9, 11, 13)):
        for y in range(5, 8 + i):
            cv.set(x, y, hexc("c8c4b8"))
        for y in range(8 + i, 14 + i * 2):
            cv.set(x, y, hexc("b8d0d8") if y % 3 else hexc("e8f4f8"))
    cv.outline(OUT)
    return cv


TROPHY = {"bronze": ramp("5a3014", "8a5428", "b47a44", "d8a070"), "silver": ramp("5a5e66", "8a909a", "c0c6ce", "eef2f6"),
          "gold": ramp("7a5410", "b88a1e", "e8c044", "fff0a0")}


def trophy(tier):
    cv = Canvas(14, 18)
    shadow(cv, 7, 16, 5, 1.5)
    pal = TROPHY[tier]
    for y in range(13, 16):
        for x in range(3, 11):
            cv.set(x, y, WOOD[2] if y > 13 else WOOD[3])
    for y in range(10, 13):
        cv.set(6, y, pal[1])
        cv.set(7, y, pal[2])
    for y in range(2, 10):
        half = 4 - max(0, y - 6) * 0.9
        for x in range(int(7 - half), int(7 + half) + 1):
            cv.set(x, y, ramp_pick(pal, 0.8 - (x - 3) * 0.08, x, y))
    for (x, y) in ((1, 3), (1, 4), (2, 5), (12, 3), (12, 4), (11, 5)):
        cv.set(x, y, pal[1])
    cv.outline(OUT)
    return cv


def icon_lure():
    cv = Canvas(16, 16)
    for y in range(4, 12):
        for x in range(5, 11):
            if ((x + 0.5 - 8) / 3) ** 2 + ((y + 0.5 - 8) / 4) ** 2 <= 1:
                cv.set(x, y, hexc("e8ecf0") if x < 8 else hexc("a8b0b8"))
    for x in range(6, 10):
        cv.set(x, 7, hexc("d03a2a"))
    for (x, y) in ((8, 12), (8, 13), (9, 14), (7, 14)):
        cv.set(x, y, hexc("707880"))
    cv.set(8, 3, hexc("707880"))
    cv.outline(OUT)
    return cv


def icon_line():
    cv = Canvas(16, 16)
    blob(cv, 8, 8, 6, 5, ramp("4a6a8a", "6a8aaa", "9ab8d0", "c8e0f0"))
    for x in range(3, 14):
        if x % 2:
            cv.set(x, 8, hexc("e8f4ff"))
    blob(cv, 8, 8, 1.6, 1.4, WOOD)
    cv.outline(OUT)
    return cv


def assets():
    a = {
        "icon_marshmallow.png": icon_marshmallow(), "icon_golden_marshmallow.png": mallow_icon("golden"),
        "icon_toasted_marshmallow.png": mallow_icon("toasted"), "icon_charred_marshmallow.png": mallow_icon("charred"),
        "icon_star_shard.png": star_shard(), "icon_firewood.png": icon_firewood(),
        "chopping_block.png": chopping_block(), "canoe.png": canoe(),
        "camp_lantern.png": camp_lantern(), "flower_pot.png": flower_pot(), "wind_chime.png": wind_chime(),
        "icon_shiny_lure.png": icon_lure(), "icon_fine_line.png": icon_line(),
    }
    for t in TROPHY:
        a["trophy_%s.png" % t] = trophy(t)
        a["icon_trophy_%s.png" % t] = fit_icon(a["trophy_%s.png" % t])
    for k in ("camp_lantern", "flower_pot", "wind_chime"):
        a["icon_%s.png" % k] = fit_icon(a["%s.png" % k])
    return a
