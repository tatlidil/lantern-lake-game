"""Item icons (16x16), fish, and M1 camp props for Lantern Lake. Used by generate_art.py.
Same toolkit and light direction as the rest of the art (upper-left light, ramps, 1 px outlines)."""
import math

from pixelart import Canvas, Rng, darken, hash2, hexc, mix, ramp_pick

OUT = hexc("1d1a1c")
BARK = [hexc("2b1a13"), hexc("46291b"), hexc("673f26"), hexc("8b5a34"), hexc("b07a46")]
WOOD = [hexc("4a2e1c"), hexc("6e4528"), hexc("8f5e36"), hexc("b07c4a"), hexc("c99a62")]
STONE = [hexc("34333b"), hexc("4f4e57"), hexc("706f74"), hexc("96938c"), hexc("bdb8aa")]
SHADOW = (12, 28, 16, 90)


def ramp(*h):
    return [hexc(x) for x in h]


def shadow(cv, cx, cy, rx, ry):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1 and cv.get(x, y)[3] == 0:
                cv.set(x, y, SHADOW)


def blob(cv, cx, cy, rx, ry, rmp, lit_bias=0.0):
    for y in range(cv.h):
        for x in range(cv.w):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1:
                cv.set(x, y, ramp_pick(rmp, 0.62 - dx * 0.3 - dy * 0.35 + lit_bias, x, y))


def line(cv, x0, y0, x1, y1, col, w=1):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n + 1):
        t = i / max(1, n)
        x, y = round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)
        for k in range(w):
            cv.set(x, y + k, col)


# ---------------------------------------------------------------- fish (side view, facing right)

FISH = {
    # body ramp, belly ramp, fin colour, (rx, ry), pattern
    "bluegill": (ramp("27403f", "35585a", "4b7470", "6c9a88", "93bfa4"), ramp("b45a22", "d77d34", "eda552"),
                 hexc("3e5a58"), (5.6, 4.0), "ear"),
    "perch": (ramp("5a5418", "857a22", "b0a334", "d4c552", "eadf86"), ramp("d8d0a0", "eee6c0", "faf6e2"),
              hexc("d0662a"), (6.2, 2.9), "bars"),
    "brook_trout": (ramp("1f2c22", "2e4232", "445e44", "60805a", "86a676"), ramp("b8441e", "d8662c", "ef9a4e"),
                    hexc("cf5a2a"), (6.6, 2.7), "brook"),
    "rainbow_trout": (ramp("3a4a44", "5a6e62", "849888", "b4c4b4", "dce6dc"), ramp("c8ccc4", "e2e6de", "f6f8f4"),
                      hexc("8a9a8a"), (6.8, 2.6), "rainbow"),
    "bass": (ramp("23361e", "35502a", "4c6c36", "6c8c48", "94b064"), ramp("cfd2a8", "e4e6c4", "f4f4e0"),
             hexc("40602e"), (6.4, 3.3), "band"),
    "catfish": (ramp("2a3036", "3e464e", "566068", "727e86", "96a2a8"), ramp("b8bcb8", "d4d8d2", "ecede8"),
                hexc("3a4248"), (7.0, 2.5), "whiskers"),
    "pike": (ramp("1f3a24", "2c5030", "3e6a3c", "5a8a4c", "80aa64"), ramp("d6d8b0", "e8eacc", "f6f6e6"),
             hexc("6a7a34"), (7.3, 2.0), "pike"),
    "walleye": (ramp("4a4418", "6e6424", "948834", "bcae54", "dcd088"), ramp("e6e0c2", "f2eedc", "fbf9f0"),
                hexc("7a6c2a"), (6.8, 2.6), "walleye"),
    # only in the morning mist
    "mooneye": (ramp("4a5a6a", "7a8c9c", "aabccc", "d4e0ea", "f2f8fc"), ramp("dce4ec", "eef2f6", "fbfdff"),
                hexc("9aaab8"), (6.2, 3.1), "mooneye"),
    "sturgeon": (ramp("2e2a26", "48423a", "665e52", "887e6e", "aaa08e"), ramp("c8c0b0", "dcd6c8", "eeeae0"),
                 hexc("4a443a"), (7.4, 2.2), "sturgeon"),
    # regional fish: marsh pools and the rocky west cove
    "pumpkinseed": (ramp("2a4a3a", "3e6a4a", "5a8a5a", "7aaa6a", "a0c88a"), ramp("c86a1a", "e88a2a", "f4b050"),
                    hexc("4a7a5a"), (5.4, 3.9), "pumpkin"),
    "smallmouth": (ramp("3a3018", "5a4a24", "7a6834", "9a884a", "bcaa6a"), ramp("d8ccaa", "eae2c8", "f6f2e4"),
                   hexc("6a5a2a"), (6.4, 3.0), "bars"),
}


def fish(kind):
    body, belly, fin, (rx, ry), pat = FISH[kind]
    cv = Canvas(16, 16)
    cx, cy = 8.6 if rx < 7 else 8.9, 8.5
    tail_x = cx - rx
    # tail fin
    for y in range(16):
        for x in range(16):
            dx = tail_x - (x + 0.5)
            if 0 <= dx <= 3.6 and abs(y + 0.5 - cy) <= 0.7 + dx * 0.9 and not (dx > 2.4 and abs(y + 0.5 - cy) < dx - 2.0):
                cv.set(x, y, fin if dx > 1 else darken(fin, 0.2))
    # dorsal and belly fins
    for k in range(int(rx)):
        x = int(cx - rx * 0.45 + k)
        h = 2 if pat in ("perch", "bars", "walleye") and k < rx * 0.6 else 1
        for j in range(1, h + 1):
            cv.set(x, int(cy - ry - j + 0.5), fin)
    cv.set(int(cx - 1), int(cy + ry + 0.5), fin)
    cv.set(int(cx), int(cy + ry + 0.5), fin)
    # body
    for y in range(16):
        for x in range(16):
            u, v = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if pat == "pike":
                v = (y + 0.5 - cy) / (ry * (1.0 - 0.25 * max(0, u)))
            if u * u + v * v > 1:
                continue
            lit = 0.66 - v * 0.42 - u * 0.08
            col = ramp_pick(belly if v > 0.35 else body, lit, x, y)
            c2 = pattern(pat, x, y, u, v)
            cv.set(x, y, c2 if c2 else col)
    # eye and mouth
    ex = int(cx + rx * 0.62)
    ey = int(cy - ry * 0.25)
    big = pat in ("walleye", "mooneye")
    cv.set(ex, ey, hexc("101014"))
    if big:
        cv.set(ex - 1, ey, hexc("e8e4c0"))
    cv.set(ex, ey - 1, hexc("f4f4f0") if not big else hexc("fff8c8"))
    mx = int(cx + rx - 0.5)
    cv.set(mx, int(cy + 0.5), darken(body[1], 0.3))
    if pat == "whiskers":
        for k in range(3):
            cv.set(mx + 1 + k // 2, int(cy + 1 + k), hexc("2a2e30"))
            cv.set(mx + 1, int(cy - k // 2), hexc("2a2e30"))
    cv.outline(OUT)
    return cv


def pattern(pat, x, y, u, v):
    h = hash2(x, y, 7)
    if pat == "ear" and 0.25 < u < 0.5 and -0.4 < v < 0.1:
        return hexc("1a2426")
    if pat == "bars" and v < 0.4 and int((u + 1) * 3.2) % 2 == 0 and abs(u) < 0.8:
        return hexc("3a3410")
    if pat == "brook":
        if v < 0.2 and h < 0.18:
            return hexc("c8d0a0")
        if -0.1 < v < 0.35 and h > 0.9:
            return hexc("e04030")
    if pat == "rainbow":
        if 0.0 < v < 0.3:
            return hexc("d27a8a") if h < 0.8 else hexc("e898a4")
        if v < 0 and h < 0.12:
            return hexc("1a1c1c")
    if pat == "band" and -0.1 < v < 0.25 and abs(u) < 0.85 and h < 0.75:
        return hexc("1e2e18")
    if pat == "pike" and v < 0.3 and h < 0.16:
        return hexc("e4e8b8")
    if pat == "walleye" and v < 0.1 and int((u + 1) * 2.5) % 2 == 0 and h < 0.5:
        return hexc("4a4214")
    if pat == "pumpkin":
        if 0.2 < u < 0.45 and -0.4 < v < 0.0:
            return hexc("d83a2a") if u > 0.35 else hexc("1a2a20")
        if v < 0.2 and h < 0.15:
            return hexc("4a9ac8")
    if pat == "mooneye" and v < -0.2 and h < 0.25:
        return hexc("f8fcff")
    if pat == "sturgeon" and abs(v + 0.45) < 0.18 and x % 2 == 0:
        return hexc("d8d0bc")   # row of bony plates
    return None


def old_boot():
    cv = Canvas(16, 16)
    leather = ramp("2a1a12", "45291a", "603c24", "7c5232", "966a44")
    for y in range(3, 12):
        for x in range(4, 9):
            cv.set(x, y, ramp_pick(leather, 0.6 - (x - 4) * 0.08, x, y))
    for y in range(9, 13):
        for x in range(4, 14):
            if not (x > 12 and y == 9):
                cv.set(x, y, ramp_pick(leather, 0.6 - (y - 9) * 0.1, x, y))
    for x in range(4, 14):
        cv.set(x, 13, hexc("2a2622"))
    cv.set(6, 6, hexc("c8b88a"))
    cv.set(6, 8, hexc("c8b88a"))
    cv.set(10, 10, hexc("3c6a3a"))   # a bit of weed
    cv.set(11, 9, hexc("3c6a3a"))
    cv.outline(OUT)
    return cv


# ---------------------------------------------------------------- icons

def icon_log():
    cv = Canvas(16, 16)
    for y in range(6, 12):
        for x in range(1, 12):
            cv.set(x, y, ramp_pick(BARK, 0.75 - (y - 6) / 6 * 0.6, x, y))
    for y in range(6, 12):
        for x in range(12, 15):
            d = math.hypot(x + 0.5 - 13.5, y + 0.5 - 9)
            cv.set(x, y, hexc("d0a46c") if int(d * 1.6) % 2 == 0 else hexc("a57a48"))
    cv.set(5, 7, hexc("53934a"))
    cv.outline(OUT)
    return cv


def icon_stone():
    cv = Canvas(16, 16)
    blob(cv, 8, 9, 5.5, 4.0, STONE)
    cv.set(6, 7, STONE[4])
    cv.outline(OUT)
    return cv


def icon_fiber():
    cv = Canvas(16, 16)
    greens = [hexc("4a7a34"), hexc("6a9a44"), hexc("8cb05a"), hexc("b4b878")]
    for i in range(6):
        x0 = 4 + i
        for y in range(2, 14):
            bend = int(math.sin(y * 0.4 + i) * 1.2)
            cv.set(x0 + bend, y, greens[(i + y // 4) % 4])
    for x in range(3, 12):
        cv.set(x, 8, hexc("b88a4a"))
        cv.set(x, 9, hexc("8a6430"))
    cv.outline(OUT)
    return cv


def icon_berries():
    cv = Canvas(16, 16)
    for (bx, by) in ((6, 9), (9, 10), (8, 7), (11, 8), (6, 12)):
        blob(cv, bx, by, 2.0, 2.0, ramp("6a0e1c", "a01e30", "d0384a", "f07080"))
    for (x, y) in ((8, 3), (9, 4), (10, 4), (7, 4), (9, 5)):
        cv.set(x, y, hexc("4a8a3a"))
    cv.outline(OUT)
    return cv


def icon_mushroom():
    cv = Canvas(16, 16)
    for y in range(8, 14):
        for x in range(7, 10):
            cv.set(x, y, hexc("eae0cc") if x < 9 else hexc("cfc2a8"))
    red = ramp("6e1a14", "a02a1e", "cf4630", "e8735a")
    for y in range(3, 9):
        for x in range(2, 15):
            dx, dy = (x + 0.5 - 8.5) / 6.2, (y + 0.5 - 8.5) / 5.0
            if dx * dx + dy * dy <= 1 and y <= 8:
                cv.set(x, y, ramp_pick(red, 0.75 - dx * 0.3 - dy * 0.2, x, y))
    for (x, y) in ((6, 5), (10, 4), (12, 6), (8, 7)):
        cv.set(x, y, hexc("faf4ea"))
    cv.outline(OUT)
    return cv


def stick(cv, x0, y0, x1, y1):
    line(cv, x0, y0, x1, y1, hexc("8b5a34"))
    line(cv, x0, y0 + 1, x1, y1 + 1, hexc("5e3c22"))


def icon_grilled_fish():
    cv = Canvas(16, 16)
    f = fish("perch")
    for y in range(16):
        for x in range(16):
            c = f.get(x, y)
            if c[3] and c != OUT:
                c = mix(c, hexc("8a4a1c"), 0.5)
                if (x + y) % 5 == 0:
                    c = hexc("3a2210")   # grill marks
            if c[3]:
                cv.set(x, y - 1, c)
    stick(cv, 0, 14, 15, 5)
    return cv


def icon_mushroom_skewer():
    cv = Canvas(16, 16)
    stick(cv, 1, 14, 14, 2)
    for (cx, cy) in ((5, 10), (8, 7), (11, 4)):
        blob(cv, cx, cy, 2.6, 2.1, ramp("8a3a1a", "c0602a", "e8944a", "f8c878"))
        cv.set(cx, cy + 2, hexc("f2e8d0"))
    cv.outline(OUT)
    return cv


def icon_rod():
    cv = Canvas(16, 16)
    line(cv, 2, 14, 13, 2, hexc("b07a46"))
    line(cv, 3, 14, 14, 2, hexc("6e4528"))
    for (x, y) in ((4, 11), (5, 11), (4, 12), (5, 12)):
        cv.set(x, y, hexc("7a7a80"))   # reel
    for y in range(3, 12):
        cv.set(14, y, hexc("e8e8e0"))   # line
    cv.set(14, 12, hexc("d03a2a"))
    cv.set(14, 13, hexc("f4f0e8"))
    cv.outline(OUT)
    return cv


def icon_axe():
    cv = Canvas(16, 16)
    line(cv, 3, 14, 11, 3, hexc("b07a46"))
    line(cv, 4, 14, 12, 3, hexc("6e4528"))
    blob(cv, 11, 4, 3.4, 2.6, STONE)
    for (x, y) in ((9, 6), (10, 6), (10, 5)):
        cv.set(x, y, hexc("c8a86a"))   # binding
    cv.outline(OUT)
    return cv


def scaled_down(cv, w, h):
    out = Canvas(w, h)
    for y in range(h):
        for x in range(w):
            out.px[y][x] = cv.px[y * cv.h // h][x * cv.w // w]
    return out


def fit_icon(cv):
    """A world sprite shrunk (nearest) into a 16x16 icon, keeping its aspect ratio."""
    k = 15.0 / max(cv.w, cv.h)
    w, h = max(1, int(cv.w * k)), max(1, int(cv.h * k))
    small = scaled_down(cv, w, h)
    out = Canvas(16, 16)
    out.blit(small, (16 - w) // 2, (16 - h) // 2 + 1)
    return out


# ---------------------------------------------------------------- world props

def workbench():
    w, h = 30, 24
    cv = Canvas(w, h)
    shadow(cv, 16, h - 3, 13, 2.5)
    for y in range(8, 13):   # top
        for x in range(2, 28):
            cv.set(x, y, ramp_pick(WOOD, 0.75 - (y - 8) * 0.06 - (0.3 if x % 7 == 0 else 0), x, y))
    for x in range(2, 28):
        cv.set(x, 13, WOOD[1])
        cv.set(x, 14, WOOD[0])
    for lx in (3, 25):   # legs
        for y in range(15, h - 3):
            cv.set(lx, y, WOOD[2])
            cv.set(lx + 1, y, WOOD[1])
    for x in range(5, 25):   # lower shelf
        cv.set(x, 18, WOOD[2])
    for (x, y) in ((6, 7), (7, 7), (8, 7), (7, 6)):   # stone on top
        cv.set(x, y, STONE[3])
    for x in range(15, 24):   # saw
        cv.set(x, 7, hexc("b8bcc0"))
        if x % 2:
            cv.set(x, 8, hexc("8a8e92"))
    cv.set(14, 7, hexc("8b5a34"))
    cv.set(13, 7, hexc("8b5a34"))
    cv.outline(OUT)
    return cv


def chest(open_=False):
    w, h = 20, 18
    cv = Canvas(w, h)
    shadow(cv, 11, h - 3, 9, 2)
    body_top = 8
    for y in range(body_top, h - 3):
        for x in range(2, 18):
            col = ramp_pick(WOOD, 0.6 - (x - 2) * 0.02 - (0.3 if y == body_top + 4 else 0), x, y)
            if x in (2, 17):
                col = hexc("6a6a70")   # iron corners
            cv.set(x, y, col)
    if open_:
        for y in range(2, body_top):
            for x in range(3, 17):
                cv.set(x, y, ramp_pick(WOOD, 0.4 + (y - 2) * 0.04, x, y))
        for x in range(3, 17):
            cv.set(x, body_top, hexc("2a1a10"))
            cv.set(x, body_top + 1, hexc("3a2616"))
    else:
        for y in range(4, body_top):
            for x in range(2, 18):
                cv.set(x, y, ramp_pick(WOOD, 0.8 - (y - 4) * 0.08, x, y))
        cv.set(9, body_top, hexc("d8b04a"))
        cv.set(10, body_top, hexc("d8b04a"))
        cv.set(9, body_top + 1, hexc("a8842a"))
        cv.set(10, body_top + 1, hexc("a8842a"))
    cv.outline(OUT)
    return cv


def bench():
    w, h = 32, 14
    cv = Canvas(w, h)
    shadow(cv, 16, h - 3, 14, 2)
    for y in range(3, 7):
        for x in range(2, 30):
            cv.set(x, y, ramp_pick(WOOD, 0.8 - (y - 3) * 0.12 - (0.25 if x % 9 == 0 else 0), x, y))
    for x in range(2, 30):
        cv.set(x, 7, WOOD[1])
    for lx in (4, 25):
        for y in range(8, h - 3):
            for x in range(lx, lx + 3):
                cv.set(x, y, ramp_pick(BARK, 0.6 - (x - lx) * 0.2, x, y))
    cv.outline(OUT)
    return cv


def pebbles():
    cv = Canvas(12, 8)
    shadow(cv, 6, 6, 5, 1.5)
    blob(cv, 4, 4, 2.6, 2.0, STONE)
    blob(cv, 8, 5, 2.0, 1.6, STONE, -0.1)
    cv.outline(OUT)
    return cv


def stubble():
    cv = Canvas(14, 12)
    r = Rng(9)
    for i in range(6):
        x = r.int(1, 12)
        for k in range(r.int(1, 3)):
            cv.set(x, 11 - k, hexc("b8a860") if k else hexc("6a8a40"))
    return cv


def bobber():
    cv = Canvas(5, 7)
    for y in range(1, 6):
        for x in range(1, 4):
            cv.set(x, y, hexc("d83a2a") if y < 3 else hexc("f4f0e8"))
    cv.set(2, 0, hexc("2a2622"))
    cv.set(1, 1, hexc("f07060"))
    cv.outline(OUT)
    return cv


def exclaim():
    cv = Canvas(7, 12)
    for y in range(1, 7):
        cv.set(3, y, hexc("fff4c0"))
        cv.set(2, y, hexc("f2c84a"))
    cv.set(2, 9, hexc("f2c84a"))
    cv.set(3, 9, hexc("fff4c0"))
    cv.outline(OUT)
    return cv


def assets(bush_fn, tent_sprite):
    a = {"fish_%s.png" % k: fish(k) for k in FISH}
    a.update({
        "old_boot.png": old_boot(),
        "icon_log.png": icon_log(), "icon_stone.png": icon_stone(), "icon_fiber.png": icon_fiber(),
        "icon_berries.png": icon_berries(), "icon_mushroom.png": icon_mushroom(),
        "icon_grilled_fish.png": icon_grilled_fish(), "icon_mushroom_skewer.png": icon_mushroom_skewer(),
        "icon_rod.png": icon_rod(), "icon_axe.png": icon_axe(),
        "workbench.png": workbench(), "chest.png": chest(False), "chest_open.png": chest(True),
        "bench.png": bench(), "pebbles.png": pebbles(), "stubble.png": stubble(),
        "bobber.png": bobber(), "exclaim.png": exclaim(),
        "berry_bush_empty.png": bush_fn(52),
    })
    a["icon_workbench.png"] = fit_icon(a["workbench.png"])
    a["icon_chest.png"] = fit_icon(a["chest.png"])
    a["icon_bench.png"] = fit_icon(a["bench.png"])
    a["icon_tent.png"] = fit_icon(tent_sprite)
    return a
