"""Original pixel-art animals for Lantern Lake (side view, facing right; shape-built like DiscoDino's
creatures). Each sheet is a row of equal frames: 0-3 walk (or swim / hop), 4 rest (graze, nibble,
dabble, sit). The owl has 2 frames (blink) and the songbird 4 (stand, hop, wings up, wings down)."""
from pixelart import Canvas, Capsule, Ellipse, hexc, render_shapes

OUT = hexc("1d1a1c")


def ramp(*h):
    return [hexc(x) for x in h]


def body(cx, cy, rx, ry, rmp, depth, belly=None, belly_from=0.35, rot=0.0):
    e = Ellipse(cx, cy, rx, ry, rmp, depth, rot=rot)
    if belly:
        e.belly_ramp, e.belly_from = belly, belly_from
    return e


def legs(xs, top, bottom, swing, rmp, far_rmp, r=0.9):
    """Four legs: (x, far?) pairs; front pair swings opposite the back pair."""
    out = []
    for i, (x, far) in enumerate(xs):
        s = swing if i % 2 == 0 else -swing
        out.append(Capsule([(x, top), (x + s * 0.5, (top + bottom) / 2), (x + s, bottom)], [r * 1.3, r, r * 0.9],
                           far_rmp if far else rmp, 0 if far else 4))
    return out


def sheet(fn, frames, w, h):
    sh = Canvas(w * frames, h)
    for i in range(frames):
        sh.blit(fn(i), i * w, 0)
    return sh


# ---------------------------------------------------------------- deer
DEER = ramp("4a2c18", "6e4224", "925a32", "b07644", "c8925a")
DEER_FAR = ramp("3a2214", "56341c", "6e4224")
DEER_BELLY = ramp("b8a080", "d8c4a4", "eee2c8")


def deer(f):
    w, h = 30, 28
    s = [0, 2, 0, -2, 0][f]
    graze = f == 4
    sh = legs([(21, False), (9, False), (19, True), (11, True)], 16, 25, s, DEER, DEER_FAR, 0.9)
    sh.append(body(14, 13, 8.5, 4.6, DEER, 2, DEER_BELLY))
    hx, hy = (25, 19) if graze else (25, 5)
    sh.append(Capsule([(20, 11), ((20 + hx) / 2 + 0.5, (11 + hy) / 2), (hx - 1, hy + 1)], [2.6, 2.0, 1.6], DEER, 3))
    sh.append(body(hx, hy, 3.0, 2.2, DEER, 5, DEER_BELLY, 0.5))
    sh.append(Ellipse(hx - 1.5, hy - 2.5, 1.2, 1.6, DEER, 6))
    sh.append(Ellipse(6, 10.5, 1.6, 1.4, ramp("c8c0b0", "eae4d8", "fbf8f2"), 3))
    cv = render_shapes(w, h, sh, OUT)
    cv.set(int(hx + 1), int(hy - 0.5), OUT)
    for (x, y) in ((12, 11), (15, 10), (17, 12)):   # faint spots
        if cv.get(x, y) != OUT and cv.get(x, y)[3]:
            cv.set(x, y, DEER[4])
    return cv


# ---------------------------------------------------------------- rabbit
RAB = ramp("5a4a3a", "7e6a54", "a08a70", "bea88a", "d6c4a6")
RAB_BELLY = ramp("cfc4b4", "e6dccc", "f6f0e6")


def rabbit(f):
    w, h = 16, 14
    dy = [0, -1, -2, -1, 0][f]
    sit = f == 4
    sh = [body(7, 9 + dy, 4.4, 3.2, RAB, 2, RAB_BELLY),
          Ellipse(4.5, 10 + dy, 2.6, 2.4, RAB, 3),
          body(11.5, 6.5 + dy, 2.6, 2.3, RAB, 4, RAB_BELLY, 0.5),
          Capsule([(11, 5 + dy), (10.5, 1 + dy if not sit else 3 + dy)], [1.0, 0.8], RAB, 5),
          Capsule([(12, 5 + dy), (12.5, 1.5 + dy if not sit else 3.5 + dy)], [0.9, 0.7], RAB, 1),
          Ellipse(2.3, 8 + dy, 1.4, 1.3, ramp("d8d0c4", "f2ece2", "ffffff"), 4),
          Capsule([(9.5, 11 + dy), (10.5, 13)], [0.9, 0.7], RAB, 4)]
    cv = render_shapes(w, h, sh, OUT)
    cv.set(13, int(6 + dy), OUT)
    return cv


# ---------------------------------------------------------------- squirrel
SQ = ramp("5a2a14", "84401e", "a85a2a", "c8763a", "e09656")
SQ_BELLY = ramp("d8c8a8", "eee2c8", "faf4e6")


def squirrel(f):
    w, h = 16, 14
    s = [0, 1, 0, -1, 0][f]
    sh = [Capsule([(5, 9), (2, 6), (3, 2), (5.5, 1.5)], [1.6, 2.4, 2.2, 1.4], SQ, 1),
          body(8, 9.5, 3.4, 2.5, SQ, 2, SQ_BELLY),
          body(11.5, 7 if f != 4 else 6, 2.2, 1.9, SQ, 4, SQ_BELLY, 0.5),
          Ellipse(10.8, 5 if f != 4 else 4, 0.7, 1.0, SQ, 5),
          Capsule([(9.5, 11), (10 + s, 13)], [0.8, 0.6], SQ, 4),
          Capsule([(6.5, 11), (6 - s, 13)], [0.9, 0.6], SQ, 4)]
    if f == 4:   # holding a nut
        sh.append(Ellipse(13, 9, 1.2, 1.2, ramp("5a3a18", "8a5a28", "b07a40"), 6))
    cv = render_shapes(w, h, sh, OUT)
    cv.set(12, 7 if f != 4 else 6, OUT)
    return cv


# ---------------------------------------------------------------- duck (mallard drake)
DUCK = ramp("5a5048", "7e746a", "a29888", "c4bcae", "e0dacc")
DUCK_HEAD = ramp("123a24", "1e5a36", "2e7a4a", "4a9a62")
DUCK_BREAST = ramp("5a2a1a", "7a3a24", "9a5034")


def duck(f):
    w, h = 16, 12
    dy = [0, 0, 1, 1, 0][f]
    dabble = f == 4
    sh = [body(7, 7 + dy, 5.4, 2.8, DUCK, 2, ramp("8a8478", "aaa498", "c4beb2"), 0.5),
          Ellipse(10.5, 7 + dy, 2.2, 2.2, DUCK_BREAST, 3)]
    if dabble:
        sh.append(Capsule([(3, 6 + dy), (1, 3 + dy)], [1.2, 0.8], DUCK, 4))   # tail up
    else:
        sh.append(Capsule([(10.5, 6 + dy), (11.5, 3 + dy)], [1.3, 1.1], DUCK_HEAD, 4))
        sh.append(body(12, 2.5 + dy, 1.9, 1.6, DUCK_HEAD, 5))
        sh.append(Capsule([(13.5, 3 + dy), (15, 3.4 + dy)], [0.8, 0.6], ramp("b07a1a", "e0a83a", "f4c85a"), 6))
        sh.append(Capsule([(1.5, 6 + dy), (3, 6 + dy)], [0.7, 0.9], ramp("1e1e22", "2e2e34", "f4f4f0"), 1))
    cv = render_shapes(w, h, sh, OUT)
    if not dabble:
        cv.set(12, int(2 + dy), OUT)
        for x in range(9, 12):   # white collar
            if cv.get(x, int(5 + dy))[3] and cv.get(x, int(5 + dy)) != OUT:
                cv.set(x, int(5 + dy), hexc("f4f4f0"))
    for x in range(2, 14):   # ripple line
        if x % 3 != 0:
            cv.set(x, 10 + dy if 10 + dy < h else h - 1, hexc("a9dde3", 200))
    return cv


# ---------------------------------------------------------------- fox
FOX = ramp("7a2e10", "a8441a", "d0622a", "e8823e", "f4a660")
FOX_BELLY = ramp("d8d0c4", "eee8de", "fbf8f2")
FOX_LEG = ramp("1e1a18", "2e2824", "463c34")


def fox(f):
    w, h = 24, 16
    s = [0, 2, 0, -2, 0][f]
    sit = f == 4
    sh = legs([(16, False), (8, False), (15, True), (9, True)], 9, 15, s, FOX_LEG, FOX_LEG, 0.7) if not sit else \
        [Capsule([(15, 10), (16, 15)], [0.9, 0.7], FOX_LEG, 4), Capsule([(9, 10), (8, 15)], [1.6, 1.0], FOX, 1)]
    sh.append(body(12, 8 if not sit else 9, 6.2, 2.9, FOX, 2, FOX_BELLY, 0.4))
    sh.append(Capsule([(6, 8), (2.5, 9.5), (1, 11)], [2.0, 2.4, 1.4], FOX, 1))
    sh.append(Ellipse(1.3, 11.3, 1.4, 1.2, FOX_BELLY, 2))
    hy = 5.5 if not sit else 4.5
    sh.append(body(18.5, hy, 2.8, 2.2, FOX, 5, FOX_BELLY, 0.45))
    sh.append(Capsule([(20.5, hy + 0.6), (23, hy + 1.2)], [1.3, 0.6], FOX, 6))
    sh.append(Ellipse(17.3, hy - 2.6, 0.9, 1.5, FOX, 6))
    sh.append(Ellipse(19.2, hy - 2.6, 0.9, 1.5, FOX, 4))
    cv = render_shapes(w, h, sh, OUT)
    cv.set(19, int(hy - 0.5), OUT)
    cv.set(23, int(hy + 1), OUT)
    return cv


# ---------------------------------------------------------------- raccoon
RAC = ramp("2e2c2a", "4a4642", "6a6460", "8c8680", "aaa49c")
RAC_MASK = ramp("141210", "1e1c1a", "2e2c2a")


def raccoon(f):
    w, h = 20, 16
    s = [0, 1.5, 0, -1.5, 0][f]
    sh = legs([(14, False), (7, False), (13, True), (8, True)], 10, 15, s, RAC_MASK, RAC_MASK, 0.9)
    sh.append(body(10.5, 9 if f != 4 else 10, 5.8, 3.6, RAC, 2, ramp("8c8680", "aaa49c", "c4beb4"), 0.5))
    sh.append(Capsule([(5, 9), (2, 11), (0.8, 13)], [2.2, 2.1, 1.6], RAC, 1))
    sh.append(body(16, 6.5 if f != 4 else 8, 2.8, 2.4, RAC, 5, ramp("c4beb4", "dedad2", "f2f0ea"), 0.4))
    sh.append(Ellipse(16.5, 6 if f != 4 else 7.5, 2.2, 0.8, RAC_MASK, 6))
    sh.append(Capsule([(18, 7.2 if f != 4 else 8.7), (19.6, 7.6 if f != 4 else 9.1)], [1.0, 0.5], RAC, 6))
    sh.append(Ellipse(15, 3.8 if f != 4 else 5.3, 0.9, 1.0, RAC, 6))
    cv = render_shapes(w, h, sh, OUT)
    for k in range(3):   # ringed tail
        x = 4 - k
        for y in range(8, 15):
            if cv.get(x, y)[3] and cv.get(x, y) != OUT and (x + y) % 2 == 0:
                cv.set(x, y, RAC_MASK[1])
    cv.set(17, int(6 if f != 4 else 7.5), hexc("f4f4f0"))
    return cv


# ---------------------------------------------------------------- cat (ginger tabby)
CAT = ramp("7a3a14", "a8561e", "d07a30", "e8984a", "f4b86c")
CAT_BELLY = ramp("e8d8c0", "f4ecdc", "fffaf0")


def cat(f):
    w, h = 16, 14
    s = [0, 1.5, 0, -1.5, 0][f]
    if f == 4:   # sitting, facing the viewer a little
        sh = [Capsule([(4, 12), (2, 10), (3, 8)], [0.9, 0.9, 0.8], CAT, 1),
              body(7, 9, 3.4, 3.6, CAT, 2, CAT_BELLY, 0.2),
              body(8.5, 4.5, 2.6, 2.3, CAT, 4, CAT_BELLY, 0.6),
              Ellipse(7, 2, 0.9, 1.3, CAT, 5), Ellipse(10, 2, 0.9, 1.3, CAT, 5)]
        cv = render_shapes(w, h, sh, OUT)
        cv.set(7, 4, OUT)
        cv.set(10, 4, OUT)
        return cv
    sh = legs([(11, False), (5, False), (10, True), (6, True)], 9, 13, s, CAT, ramp("5a2a10", "7a3a14", "a8561e"), 0.7)
    sh.append(body(8, 8, 4.4, 2.3, CAT, 2, CAT_BELLY, 0.45))
    sh.append(Capsule([(4, 7.5), (2, 5), (2.5, 2)], [0.9, 0.9, 0.8], CAT, 1))
    sh.append(body(12.5, 6, 2.3, 2.0, CAT, 5, CAT_BELLY, 0.5))
    sh.append(Ellipse(11.6, 3.6, 0.8, 1.2, CAT, 6))
    sh.append(Ellipse(13.4, 3.6, 0.8, 1.2, CAT, 4))
    cv = render_shapes(w, h, sh, OUT)
    cv.set(13, 6, OUT)
    for x in range(5, 11, 2):   # tabby stripes
        if cv.get(x, 7) != OUT and cv.get(x, 7)[3]:
            cv.set(x, 7, CAT[1])
    return cv


# ---------------------------------------------------------------- owl (front view, perched)
OWL = ramp("3a2c20", "5a4430", "7e6244", "a08460", "c4a882")


def owl(f):
    w, h = 14, 16
    sh = [body(7, 10, 4.6, 5.0, OWL, 2, ramp("b8a888", "d4c4a4", "ece0c4"), 0.1),
          body(7, 5, 4.0, 3.4, OWL, 3),
          Ellipse(4, 2, 1.0, 1.6, OWL, 4), Ellipse(10, 2, 1.0, 1.6, OWL, 4)]
    cv = render_shapes(w, h, sh, OUT)
    for ex in (5, 9):
        if f == 0:
            cv.set(ex, 5, hexc("f2c83a"))
            cv.set(ex, 4, hexc("f2c83a"))
            cv.set(ex + (1 if ex < 7 else -1), 5, OUT)
        else:
            cv.set(ex, 5, OWL[1])
    cv.set(7, 7, hexc("c8a040"))
    for x in range(4, 11):   # the branch it sits on
        cv.set(x, 15, hexc("5a3a1a"))
    return cv


# ---------------------------------------------------------------- songbird
BIRD = ramp("4a3424", "6e5038", "927050", "b4926c", "d0b08a")


def bird(f):
    w, h = 10, 9
    dy = -1 if f == 1 else (-2 if f >= 2 else 0)
    sh = [body(4.5, 5 + dy, 2.6, 1.8, BIRD, 2, ramp("c4b49a", "e0d4bc", "f4ecdc"), 0.3),
          body(7, 3.6 + dy, 1.5, 1.4, BIRD, 3),
          Capsule([(2.5, 5 + dy), (0.5, 4 + dy)], [0.8, 0.6], BIRD, 1)]
    if f == 2:
        sh.append(Capsule([(4, 4 + dy), (3, 0.5)], [1.2, 0.6], BIRD, 4))
    elif f == 3:
        sh.append(Capsule([(4, 5 + dy), (3, 8)], [1.2, 0.6], BIRD, 4))
    cv = render_shapes(w, h, sh, OUT)
    cv.set(8, int(3 + dy), OUT)
    cv.set(9, int(4 + dy), hexc("d8a03a"))
    if f < 2:
        cv.set(4, 8, hexc("5a3a1a"))
        cv.set(5, 8, hexc("5a3a1a"))
    return cv


def assets():
    return {
        "animal_deer.png": sheet(deer, 5, 30, 28),
        "animal_rabbit.png": sheet(rabbit, 5, 16, 14),
        "animal_squirrel.png": sheet(squirrel, 5, 16, 14),
        "animal_duck.png": sheet(duck, 5, 16, 12),
        "animal_fox.png": sheet(fox, 5, 24, 16),
        "animal_raccoon.png": sheet(raccoon, 5, 20, 16),
        "animal_cat.png": sheet(cat, 5, 16, 14),
        "animal_owl.png": sheet(owl, 2, 14, 16),
        "animal_bird.png": sheet(bird, 4, 10, 9),
    }
