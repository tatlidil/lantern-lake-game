"""Tiny pure-Python pixel-art toolkit (no dependencies) used to generate DiscoDino's original art.

Canvas holds RGBA tuples. Shapes are rendered into a "material" buffer with shading computed from a
top-left light direction, quantized to a colour ramp with ordered dithering, then outlined.
"""
import math
import struct
import zlib

BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
LIGHT = (-0.55, -0.83)  # light comes from the upper left


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c1, c2, t):
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(4))


def darken(c, t):
    return mix(c, (18, 20, 28, c[3]), t)


class Rng:
    """Deterministic xorshift RNG (stable across Python versions)."""

    def __init__(self, seed):
        self.s = (seed * 2654435761 + 1) & 0xFFFFFFFF or 1

    def next(self):
        s = self.s
        s ^= (s << 13) & 0xFFFFFFFF
        s ^= s >> 17
        s ^= (s << 5) & 0xFFFFFFFF
        self.s = s & 0xFFFFFFFF
        return self.s / 4294967296.0

    def range(self, a, b):
        return a + (b - a) * self.next()

    def int(self, a, b):
        return int(math.floor(self.range(a, b + 1)))

    def chance(self, p):
        return self.next() < p


def hash2(x, y, seed=0):
    h = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return (h ^ (h >> 16)) / 4294967296.0


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[(0, 0, 0, 0)] * w for _ in range(h)]

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return (0, 0, 0, 0)

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h and c is not None:
            if c[3] >= 255 or self.px[y][x][3] == 0:
                self.px[y][x] = c
            else:
                a = c[3] / 255.0
                b = self.px[y][x]
                self.px[y][x] = (int(b[0] + (c[0] - b[0]) * a), int(b[1] + (c[1] - b[1]) * a),
                                 int(b[2] + (c[2] - b[2]) * a), max(b[3], c[3]))

    def rect(self, x0, y0, w, h, c):
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                self.set(x, y, c)

    def ellipse(self, cx, cy, rx, ry, c):
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    self.set(x, y, c)

    def blit(self, other, ox, oy, flip=False):
        for y in range(other.h):
            for x in range(other.w):
                c = other.px[y][other.w - 1 - x if flip else x]
                if c[3] > 0:
                    self.set(ox + x, oy + y, c)

    def outline(self, color, only_outside=True):
        """Adds a 1px outline around opaque pixels (drawn on transparent neighbours)."""
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x][3] != 0:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    n = self.get(x + dx, y + dy)
                    if n[3] >= 200:
                        add.append((x, y))
                        break
        for x, y in add:
            self.px[y][x] = color

    def save(self, path, scale=1):
        w, h = self.w * scale, self.h * scale
        raw = bytearray()
        for y in range(h):
            raw.append(0)
            row = self.px[y // scale]
            for x in range(w):
                raw.extend(row[x // scale])
        def chunk(tag, data):
            c = struct.pack(">I", len(data)) + tag + data
            return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
        png += chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
        with open(path, "wb") as f:
            f.write(png)


def ramp_pick(ramp, t, x, y):
    """t in 0..1 (0 dark, 1 light) -> ramp colour with 4x4 ordered dithering between steps."""
    t = max(0.0, min(0.999, t))
    f = t * (len(ramp) - 1)
    i = int(f)
    frac = f - i
    # Dither only in a narrow band around the step (cleaner, less noisy shading).
    if frac > 0.62:
        return ramp[min(i + 1, len(ramp) - 1)]
    if frac > 0.38 and i + 1 < len(ramp) and (x + y) % 2 == 0:
        return ramp[i + 1]
    return ramp[i]


# ---------------------------------------------------------------- shape sprites

class Shape:
    """Base: covers(x, y) -> normal (nx, ny) in -1..1 or None."""
    ramp = None
    depth = 0

    def normal(self, x, y):
        return None


class Ellipse(Shape):
    def __init__(self, cx, cy, rx, ry, ramp, depth=0, rot=0.0):
        self.cx, self.cy, self.rx, self.ry, self.ramp, self.depth = cx, cy, rx, ry, ramp, depth
        self.cos, self.sin = math.cos(rot), math.sin(rot)

    def normal(self, x, y):
        dx, dy = x + 0.5 - self.cx, y + 0.5 - self.cy
        u = (dx * self.cos + dy * self.sin) / self.rx
        v = (-dx * self.sin + dy * self.cos) / self.ry
        if u * u + v * v <= 1.0:
            nx = u * self.cos - v * self.sin
            ny = u * self.sin + v * self.cos
            return (nx, ny)
        return None


class Capsule(Shape):
    """Tapered polyline: points [(x, y)], radii [r] per point."""

    def __init__(self, pts, radii, ramp, depth=0, material_fn=None):
        self.pts, self.radii, self.ramp, self.depth = pts, radii, ramp, depth
        self.material_fn = material_fn  # optional f(along_px, x, y) -> ramp
        self._len = []
        total = 0.0
        for i in range(len(pts) - 1):
            seg = math.dist(pts[i], pts[i + 1])
            self._len.append(total)
            total += seg
        self.total = total

    def normal(self, x, y):
        px, py = x + 0.5, y + 0.5
        best = None
        for i in range(len(self.pts) - 1):
            (ax, ay), (bx, by) = self.pts[i], self.pts[i + 1]
            vx, vy = bx - ax, by - ay
            l2 = vx * vx + vy * vy or 1e-6
            t = max(0.0, min(1.0, ((px - ax) * vx + (py - ay) * vy) / l2))
            qx, qy = ax + vx * t, ay + vy * t
            r = self.radii[i] + (self.radii[i + 1] - self.radii[i]) * t
            d = math.hypot(px - qx, py - qy)
            if d <= r and (best is None or d / r < best[0]):
                along = self._len[i] + math.sqrt(l2) * t
                best = (d / max(r, 0.01), (px - qx) / max(r, 0.01), (py - qy) / max(r, 0.01), along)
        if best is None:
            return None
        self._along = best[3]
        return (best[1], best[2])

    def ramp_at(self, x, y):
        if self.material_fn:
            return self.material_fn(self._along, x, y)
        return self.ramp


class Poly(Shape):
    def __init__(self, pts, ramp, depth=0, flat=0.55):
        self.pts, self.ramp, self.depth, self.flat = pts, ramp, depth, flat
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        self.cx, self.cy = sum(xs) / len(xs), sum(ys) / len(ys)
        self.hw, self.hh = max(1, (max(xs) - min(xs)) / 2), max(1, (max(ys) - min(ys)) / 2)

    def normal(self, x, y):
        px, py = x + 0.5, y + 0.5
        inside = False
        n = len(self.pts)
        j = n - 1
        for i in range(n):
            xi, yi = self.pts[i]
            xj, yj = self.pts[j]
            if (yi > py) != (yj > py) and px < (xj - xi) * (py - yi) / (yj - yi + 1e-9) + xi:
                inside = not inside
            j = i
        if not inside:
            return None
        return ((px - self.cx) / self.hw * self.flat, (py - self.cy) / self.hh * self.flat)


def render_shapes(w, h, shapes, outline_color, belly=None, inner_lines=True):
    """Renders shapes (sorted by depth, later = in front). `belly` = (ramp, y_start_fn) for
    countershading: pixels in the lower part of a shape with `.belly=True` use the belly ramp."""
    cv = Canvas(w, h)
    owner = [[None] * w for _ in range(h)]
    order = sorted(range(len(shapes)), key=lambda i: shapes[i].depth)
    for y in range(h):
        for x in range(w):
            for i in reversed(order):
                s = shapes[i]
                n = s.normal(x, y)
                if n is None:
                    continue
                nx, ny = n
                lit = 0.5 + 0.5 * (-(nx * LIGHT[0] + ny * LIGHT[1]))
                lit = lit * 0.85 + 0.1
                rim = math.hypot(nx, ny)
                if rim > 0.85:
                    lit -= 0.12
                ramp = s.ramp_at(x, y) if hasattr(s, "ramp_at") else s.ramp
                if getattr(s, "belly_ramp", None) is not None and ny > getattr(s, "belly_from", 0.35):
                    ramp = s.belly_ramp
                    lit += 0.1
                cv.px[y][x] = ramp_pick(ramp, lit, x, y)
                owner[y][x] = i
                break
    if inner_lines:
        # Darken edges where a front shape overlaps a different shape (limb separation).
        add = []
        for y in range(h):
            for x in range(w):
                o = owner[y][x]
                if o is None:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < w and 0 <= yy < h:
                        o2 = owner[yy][xx]
                        if o2 is not None and o2 != o and shapes[o2].depth > shapes[o].depth:
                            add.append((x, y))
                            break
        for x, y in add:
            cv.px[y][x] = darken(cv.px[y][x], 0.45)
    cv.outline(outline_color)
    return cv
