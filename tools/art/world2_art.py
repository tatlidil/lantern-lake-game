"""Art for the bigger world and the kitchen garden: beach sand, rocky ground and marsh grass tiles,
cliffs and the waterfall, apple / linden / hazel trees, mint, the garden bed and crops, the cooking
pot, produce, dishes, teas and tools. Same toolkit and light as the rest of Lantern Lake."""
import math

from items_art import OUT, STONE, WOOD, BARK, blob, fit_icon, line, ramp, shadow, stick
from pixelart import Canvas, Rng, darken, hash2, hexc, mix, ramp_pick

T = 16
SAND = [hexc("b99a68"), hexc("d2b784"), hexc("e5d09f"), hexc("f0e2b8")]
ROCK = [hexc("5a5852"), hexc("767268"), hexc("948e82"), hexc("b4ac9c")]


# ---------------------------------------------------------------- tiles

def masked_tile(base, mask, seed, ramp_, inset=2, specks=None):
    """Ground patch over `base` following the 4-bit neighbour mask (like the trail)."""
    from generate_art import mask_inside
    c = Canvas(T, T)
    c.blit(base, 0, 0)
    for y in range(T):
        for x in range(T):
            if mask_inside(x, y, mask, inset, seed):
                n = hash2(x, y, seed + 11)
                col = ramp_[2] if n < 0.55 else (ramp_[1] if n < 0.85 else ramp_[3])
                if not mask_inside(x, y, mask, inset + 1, seed):
                    col = ramp_[1]
                c.set(x, y, col)
    if specks:
        r = Rng(seed + mask * 5)
        for _ in range(4):
            x, y = r.int(2, T - 3), r.int(2, T - 3)
            if mask_inside(x, y, mask, inset + 1, seed):
                c.set(x, y, specks[0])
                c.set(x + 1, y, specks[1])
    return c


def marsh_grass(seed):
    c = Canvas(T, T)
    main, alt, tuft = hexc("4a7a46"), hexc("56884c"), hexc("3a6438")
    for y in range(T):
        for x in range(T):
            n = hash2((x // 4) % 4, (y // 4) % 4, seed) * 0.7 + hash2(x, y, seed + 3) * 0.3
            c.set(x, y, alt if n > 0.75 else main)
    r = Rng(seed * 7 + 1)
    for _ in range(4):
        x, y = r.int(1, T - 3), r.int(2, T - 3)
        for k in range(3):
            c.set(x + (k % 2), y - k, tuft)
    if r.chance(0.5):   # a little puddle glint
        x, y = r.int(3, T - 5), r.int(4, T - 4)
        for k in range(3):
            c.set(x + k, y, hexc("5a7a88"))
        c.set(x + 1, y, hexc("8ab0bc"))
    return c


def tile_rows(grass_tile):
    """Rows 6-8 of the atlas: beach sand masks, rocky ground masks, marsh grass variants."""
    rows = Canvas(T * 16, T * 3)
    for m in range(16):
        rows.blit(masked_tile(grass_tile(m + 600), m, 600 + m, SAND, 2, (hexc("e8dcc0"), hexc("c8a878"))), m * T, 0)
        rows.blit(masked_tile(grass_tile(m + 640, forest=True), m, 640 + m, ROCK, 1, (STONE[1], STONE[3])), m * T, T)
    for i in range(8):
        rows.blit(marsh_grass(700 + i), i * T, T * 2)
    return rows


# ---------------------------------------------------------------- landscape props

def cliff(seed):
    """A chunk of rock face with a grassy lip: the northern hills' edge."""
    w, h = 34, 34
    cv = Canvas(w, h)
    r = Rng(seed)
    for y in range(6, h - 2):
        for x in range(1, w - 1):
            t = (y - 6) / (h - 8)
            if x < 2 + (1 - t) * 2 or x > w - 3 - (1 - t) * 2:
                continue
            band = int((y + hash2(x // 5, 0, seed) * 4) / 5)
            lit = 0.75 - t * 0.35 - (x / w) * 0.2 - (0.25 if (y + int(hash2(x // 6, band, seed) * 3)) % 5 == 0 else 0)
            cv.set(x, y, ramp_pick(ROCK, lit, x, y))
    for x in range(1, w - 1):   # grassy lip
        for y in range(3, 7 + int(hash2(x, 1, seed) * 2)):
            cv.set(x, y, hexc("53934a") if y < 5 else hexc("3b7340"))
    for _ in range(4):
        x = r.int(4, w - 5)
        cv.set(x, 2, hexc("78b457"))
    cv.outline(OUT)
    return cv


def waterfall(frame):
    w, h = 36, 56
    cv = Canvas(w, h)
    for y in range(4, h - 6):   # rock sides
        for x in list(range(1, 9)) + list(range(w - 9, w - 1)):
            cv.set(x, y, ramp_pick(ROCK, 0.7 - (y / h) * 0.3 - (0.3 if (x + y) % 7 == 0 else 0), x, y))
    for y in range(2, h - 8):   # falling water
        for x in range(9, w - 9):
            k = (y + frame * 3 + int(hash2(x, 0, 3) * 6)) % 6
            col = hexc("e8f6fa") if k == 0 else (hexc("a9dde3") if k < 3 else hexc("5aa7bd"))
            cv.set(x, y, col)
    for y in range(h - 10, h - 2):   # foam pool
        for x in range(4, w - 4):
            if ((x + 0.5 - w / 2) / (w / 2 - 4)) ** 2 + ((y + 0.5 - (h - 6)) / 4.5) ** 2 <= 1:
                cv.set(x, y, hexc("f4fbfd") if hash2(x, y + frame, 9) < 0.55 else hexc("a9dde3"))
    for x in range(1, w - 1):
        cv.set(x, 3, hexc("53934a"))
    cv.outline(OUT)
    return cv


def fruit_tree(seed, fruit=None, blossom=None, w=72, h=88, leaf=None):
    from generate_art import LEAF, canopy, trunk
    cv = Canvas(w, h)
    cx = w // 2
    shadow(cv, cx + 4, h - 7, w * 0.36, 7)
    trunk(cv, cx, int(h * 0.5), h - 6, 8, seed)
    canopy(cv, cx, int(h * 0.36), w * 0.42, seed, ramp=leaf or LEAF)
    r = Rng(seed + 3)
    if fruit or blossom:
        placed = 0
        tries = 0
        while placed < (14 if fruit else 30) and tries < 600:
            tries += 1
            x, y = r.int(8, w - 9), r.int(6, int(h * 0.6))
            c = cv.get(x, y)
            if c[3] == 255 and c != hexc("13261c"):
                if fruit:
                    cv.set(x, y, fruit[0])
                    cv.set(x + 1, y, fruit[1])
                    cv.set(x, y + 1, fruit[1])
                    cv.set(x, y - 1, hexc("ffffff", 160))
                else:
                    cv.set(x, y, blossom[placed % 2])
                placed += 1
    return cv


def mint(picked=False):
    cv = Canvas(14, 12)
    shadow(cv, 7, 10, 5, 1.5)
    if picked:
        for x in (4, 7, 10):
            cv.set(x, 10, hexc("3b7340"))
            cv.set(x, 9, hexc("53934a"))
        return cv
    leaf = ramp("2e6a3a", "3f8a4a", "5aaa5e", "86cc80")
    for (lx, ly) in ((4, 6), (9, 5), (7, 3), (3, 3), (10, 8), (6, 8)):
        blob(cv, lx, ly, 2.0, 1.5, leaf)
    for y in range(4, 11):
        cv.set(7, y, hexc("2e6a3a"))
    cv.outline(hexc("163a20"))
    return cv


def hazel(seed, nuts=True):
    from generate_art import bush
    cv = bush(seed, w=32, h=26)
    if nuts:
        r = Rng(seed + 5)
        for _ in range(7):
            x, y = r.int(5, 26), r.int(4, 15)
            if cv.get(x, y)[3] == 255:
                cv.set(x, y, hexc("a8743e"))
                cv.set(x + 1, y, hexc("7a5028"))
    return cv


def garden_bed(wet=False):
    w, h = 18, 14
    cv = Canvas(w, h)
    shadow(cv, 9, 12, 8, 1.5)
    soil = ramp("2e1e14", "46301e", "5e4028", "7a5434") if wet else ramp("5a4028", "7a5838", "94704a", "ae8a5e")
    for y in range(3, 11):
        for x in range(2, 16):
            cv.set(x, y, ramp_pick(soil, 0.6 - (0.25 if y % 3 == 0 else 0) + hash2(x, y, 5) * 0.15, x, y))
    for x in range(1, 17):
        cv.set(x, 2, WOOD[3])
        cv.set(x, 11, WOOD[1])
    for y in range(2, 12):
        cv.set(1, y, WOOD[2])
        cv.set(16, y, WOOD[2])
    cv.outline(OUT)
    return cv


CROPS = {
    "potato": (ramp("2e6a3a", "3f8a4a", "5aaa5e", "86cc80"), hexc("f0e8f4")),
    "carrot": (ramp("3a7a2a", "4f9a36", "70bc48", "a0dc6a"), hexc("e8782a")),
    "tomato": (ramp("2e6230", "3e7e3c", "58a04e", "7cc068"), hexc("d83a2a")),
}


def crop(kind, stage):
    """Stage 1 sprout, 2 young plant, 3 ready to harvest."""
    leaf, accent = CROPS[kind]
    cv = Canvas(16, 18)
    base = 15
    if stage == 1:
        for (x, y) in ((7, base), (7, base - 1), (6, base - 2), (8, base - 2)):
            cv.set(x, y, leaf[2])
    elif stage == 2:
        for k in range(5):
            line(cv, 8, base, 3 + k * 2.5, base - 4 - (k % 2) * 2, leaf[1 + k % 3])
        blob(cv, 8, base - 4, 3.0, 2.0, leaf)
    else:
        if kind == "tomato":
            for y in range(base - 12, base + 1):
                cv.set(8, y, hexc("6a5030"))
            blob(cv, 8, base - 7, 5.0, 5.5, leaf)
            for (x, y) in ((5, base - 7), (10, base - 5), (8, base - 10), (11, base - 9)):
                cv.set(x, y, accent)
                cv.set(x + 1, y, darken(accent, 0.2))
                cv.set(x, y - 1, hexc("ffffff", 160))
        elif kind == "carrot":
            for k in range(7):
                line(cv, 8, base - 1, 2 + k * 2, base - 9 - (k % 3) * 2, leaf[1 + k % 3])
            cv.set(7, base, accent)
            cv.set(8, base, accent)
            cv.set(9, base, darken(accent, 0.2))
        else:
            blob(cv, 8, base - 5, 6.0, 4.5, leaf)
            for (x, y) in ((5, base - 8), (9, base - 9), (11, base - 6)):
                cv.set(x, y, accent)
                cv.set(x, y - 1, hexc("f6e070"))
    cv.outline(hexc("163a20"))
    return cv


def cooking_pot():
    """An iron pot on a little stone ring, a wisp of steam."""
    w, h = 20, 22
    cv = Canvas(w, h)
    shadow(cv, 10, 19, 8, 2)
    for i in range(7):
        a = i / 7 * math.tau
        blob(cv, 10 + math.cos(a) * 7, 17 + math.sin(a) * 2.5, 2.0, 1.4, STONE)
    iron = ramp("1e1e22", "2e2e34", "46464e", "62626a")
    blob(cv, 10, 12, 7.0, 5.0, iron)
    for x in range(4, 17):
        cv.set(x, 8, iron[3])
        cv.set(x, 9, hexc("8a5a2a"))   # stew inside
    for (x, y) in ((8, 5), (9, 4), (11, 3), (12, 2)):
        cv.set(x, y, (240, 240, 240, 150))
    cv.outline(OUT)
    return cv


# ---------------------------------------------------------------- produce, dishes, tools

def produce(kind):
    cv = Canvas(16, 16)
    if kind == "potato":
        blob(cv, 8, 9, 5.5, 4.2, ramp("6a4a24", "946a38", "b88c54", "d4ac72"))
        for (x, y) in ((6, 8), (10, 10), (8, 11)):
            cv.set(x, y, hexc("6a4a24"))
    elif kind == "carrot":
        for k in range(9):
            for d in range(-2 + k // 4, 3 - k // 4):
                cv.set(4 + k, 10 - k // 2 + d, hexc("e8782a") if d < 1 else hexc("c05a1a"))
        for k in range(4):
            line(cv, 12, 5, 13 + k % 2, 1 + k, hexc("4f9a36"))
    elif kind == "tomato":
        blob(cv, 8, 9, 5.5, 5.0, ramp("8a1810", "c02a1c", "e04a32", "f07a5a"))
        for (x, y) in ((7, 4), (8, 4), (9, 4), (8, 3)):
            cv.set(x, y, hexc("3e7e3c"))
    elif kind == "apple":
        blob(cv, 8, 9, 5.5, 5.2, ramp("7a1a14", "b02e22", "d84a34", "f08a64"))
        cv.set(8, 3, hexc("5a3a1a"))
        cv.set(9, 3, hexc("4f9a36"))
        cv.set(10, 2, hexc("4f9a36"))
    elif kind == "hazelnut":
        for (cx, cy) in ((6, 9), (10, 10), (8, 6)):
            blob(cv, cx, cy, 2.6, 2.4, ramp("5a3a18", "8a5a28", "b07a40", "c89a60"))
    elif kind == "mint":
        for (lx, ly) in ((6, 7), (10, 6), (8, 10), (5, 11), (11, 10)):
            blob(cv, lx, ly, 2.4, 1.7, ramp("2e6a3a", "3f8a4a", "5aaa5e", "86cc80"))
    elif kind == "linden":
        for (lx, ly) in ((5, 6), (9, 5), (11, 9), (7, 10)):
            blob(cv, lx, ly, 1.8, 1.8, ramp("b8a83a", "d8c858", "eee080", "fbf4c0"))
        line(cv, 3, 13, 12, 3, hexc("a8b860"))
    elif kind == "feather":
        line(cv, 4, 13, 12, 3, hexc("5a4a3a"))
        for k in range(8):
            line(cv, 5 + k, 12 - k * 1.2, 2 + k, 8 - k, hexc("c8b8a0") if k % 2 else hexc("8a7a6a"))
    elif kind == "pebble":
        blob(cv, 8, 9, 5.0, 3.8, ramp("4a5a7a", "6a8ab0", "9ac0e0", "d0eaff"))
        cv.set(6, 7, hexc("ffffff"))
    cv.outline(OUT)
    return cv


def seeds(kind):
    """A small paper seed packet with the crop drawn on it."""
    cv = Canvas(16, 16)
    for y in range(2, 15):
        for x in range(3, 13):
            cv.set(x, y, hexc("e8dcc0") if y > 3 else hexc("c8b890"))
    small = produce(kind)
    for y in range(16):
        for x in range(16):
            c = small.get(x, y)
            if c[3] and c != OUT:
                cv.set(4 + x // 2, 5 + y // 2, c)
    cv.outline(OUT)
    return cv


DISHES = {
    "fish_stew": (hexc("c89a5a"), hexc("e8d0a0"), hexc("f07a3a")),
    "mushroom_stew": (hexc("7a5434"), hexc("a8784a"), hexc("e8dcc0")),
    "veggie_soup": (hexc("d06a2a"), hexc("e88a44"), hexc("4f9a36")),
    "tomato_soup": (hexc("b8281c"), hexc("d84a32"), hexc("5aaa5e")),
    "berry_jam": (hexc("7a1028"), hexc("a8203c"), hexc("f4f0e8")),
}


def dish(kind):
    """A wooden bowl with the dish in it (jam: a little jar)."""
    a, b, garnish = DISHES[kind]
    cv = Canvas(16, 16)
    if kind == "berry_jam":
        for y in range(5, 15):
            for x in range(4, 12):
                cv.set(x, y, b if (x + y) % 4 else a)
        for x in range(4, 12):
            cv.set(x, 4, hexc("e8dcc0"))
            cv.set(x, 3, hexc("c83c2a") if x % 2 else hexc("f4f0e8"))
    else:
        for y in range(8, 14):
            half = 7 - (y - 8) * 0.8
            for x in range(int(8 - half), int(8 + half) + 1):
                cv.set(x, y, ramp_pick(WOOD, 0.7 - (y - 8) * 0.08, x, y))
        for x in range(2, 15):
            cv.set(x, 7, b if x % 3 else a)
            cv.set(x, 6, a if 3 < x < 13 else (0, 0, 0, 0))
        cv.set(7, 6, garnish)
        cv.set(10, 6, garnish)
        for (x, y) in ((6, 3), (7, 2), (9, 4), (10, 3)):
            cv.set(x, y, (240, 240, 240, 150))
    cv.outline(OUT)
    return cv


def tea(kind):
    col = {"mint_tea": hexc("8aba5a"), "linden_tea": hexc("e0c058"), "berry_tea": hexc("b03a4a")}[kind]
    cv = Canvas(16, 16)
    for y in range(6, 14):
        for x in range(3, 11):
            cv.set(x, y, hexc("eae0cc") if x < 9 else hexc("cfc2a8"))
    for x in range(4, 10):
        cv.set(x, 6, col)
    for y in range(8, 12):
        cv.set(12, y, hexc("cfc2a8"))
    cv.set(11, 8, hexc("cfc2a8"))
    cv.set(11, 11, hexc("cfc2a8"))
    for (x, y) in ((5, 3), (6, 2), (8, 4), (8, 1)):
        cv.set(x, y, (240, 240, 240, 150))
    cv.outline(OUT)
    return cv


def baked(kind):
    cv = produce(kind)
    for y in range(16):
        for x in range(16):
            c = cv.get(x, y)
            if c[3] and c != OUT:
                cv.set(x, y, mix(c, hexc("5a3014"), 0.35))
    return cv


def kettle():
    cv = Canvas(16, 16)
    blob(cv, 8, 10, 5.5, 4.5, ramp("2e2e34", "46464e", "62626a", "86868e"))
    line(cv, 12, 9, 15, 6, hexc("46464e"))
    for x in range(5, 12):
        cv.set(x, 4, hexc("46464e"))
    cv.set(4, 5, hexc("46464e"))
    cv.set(12, 5, hexc("46464e"))
    cv.outline(OUT)
    return cv


def watering_can():
    cv = Canvas(16, 16)
    for y in range(7, 14):
        for x in range(3, 11):
            cv.set(x, y, hexc("5a8aa8") if x < 8 else hexc("3e6a88"))
    line(cv, 10, 10, 15, 5, hexc("3e6a88"))
    for x in range(4, 10):
        cv.set(x, 5, hexc("3e6a88"))
    cv.set(4, 6, hexc("3e6a88"))
    cv.set(9, 6, hexc("3e6a88"))
    cv.set(15, 4, hexc("a9dde3"))
    cv.outline(OUT)
    return cv


def assets():
    from generate_art import AUTUMN
    a = {
        "cliff.png": cliff(3), "cliff_b.png": cliff(4),
        "waterfall.png": None,
        "apple_tree.png": fruit_tree(91, fruit=(hexc("d03a2a"), hexc("8a1a14"))),
        "apple_tree_bare.png": fruit_tree(91),
        "linden.png": fruit_tree(92, blossom=(hexc("f2e890"), hexc("fbf4c0")), w=76, h=92),
        "linden_bare.png": fruit_tree(92, w=76, h=92),
        "mint.png": mint(), "mint_picked.png": mint(True),
        "hazel.png": hazel(93), "hazel_bare.png": hazel(93, False),
        "garden_bed.png": garden_bed(), "garden_bed_wet.png": garden_bed(True),
        "cooking_pot.png": cooking_pot(),
        "icon_kettle.png": kettle(), "icon_watering_can.png": watering_can(),
    }
    wf = Canvas(36 * 2, 56)
    for i in range(2):
        wf.blit(waterfall(i), i * 36, 0)
    a["waterfall.png"] = wf
    for k in CROPS:
        for s in (1, 2, 3):
            a["crop_%s_%d.png" % (k, s)] = crop(k, s)
        a["icon_seeds_%s.png" % k] = seeds(k)
    for k in ("potato", "carrot", "tomato", "apple", "hazelnut", "mint", "linden", "feather", "pebble"):
        a["icon_%s.png" % k] = produce(k)
    for k in DISHES:
        a["icon_%s.png" % k] = dish(k)
    for k in ("mint_tea", "linden_tea", "berry_tea"):
        a["icon_%s.png" % k] = tea(k)
    for k in ("potato", "apple", "hazelnut"):
        a["icon_baked_%s.png" % k] = baked(k)
    a["icon_cooking_pot.png"] = fit_icon(a["cooking_pot.png"])
    a["icon_garden_bed.png"] = fit_icon(a["garden_bed.png"])
    return a
