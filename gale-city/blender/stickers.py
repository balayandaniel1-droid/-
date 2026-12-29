"""Gale City: flat icons of the interface: bright shapes with a thick black outline, like stickers.
Drawn on a square of 100 x 100 (x to the right, y up, the middle is 0, 0) and built like every other model."""
import math
from kit import area, clean, split

STICKERS = {}
UNIT, STEP, THICK = .04, .05, .03  # studs: one unit of the drawing, distance between layers, thickness of a layer
EDGE = 7  # width of the outline
K, W, SHADE = "0B0B12", "FFFFFF", "C3D0EE"


def sticker(fn):
    def build(a):
        fn(Art(a))
    STICKERS["Sticker" + fn.__name__] = (build, None)
    return fn


def turn(points, degrees, x=0, y=0):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return [(x + px * c - py * s, y + px * s + py * c) for px, py in points]


def oval(x, y, rx, ry=None, n=28, tilt=0):
    ry = rx if ry is None else ry
    return turn([(rx * math.cos(2 * math.pi * i / n), ry * math.sin(2 * math.pi * i / n)) for i in range(n)], tilt, x, y)


def rounded(x0, y0, x1, y1, r):
    r = min(r, (x1 - x0) / 2, (y1 - y0) / 2)
    out = []
    for cx, cy, start in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)):
        out += [(cx + r * math.cos(math.radians(start + 22.5 * i)), cy + r * math.sin(math.radians(start + 22.5 * i))) for i in range(5)]
    return out


def curve(*points, n=8):
    """Smooth line through quadratic pieces: point, handle, point, handle, point ..."""
    out = [points[0]]
    for i in range(0, len(points) - 2, 2):
        a, b, c = points[i:i + 3]
        for k in range(1, n + 1):
            t = k / n
            out.append(tuple((1 - t) ** 2 * p + 2 * t * (1 - t) * q + t * t * r for p, q, r in zip(a, b, c)))
    return out


def mirror(points):
    """Adds the mirrored half of a shape that starts and ends on the vertical axis."""
    return list(points) + [(-x, y) for x, y in reversed(points) if abs(x) > 1e-6]


class Art:
    def __init__(self, asset):
        self.asset, self.layer, self.tilt = asset, 1, 0

    def up(self):
        """The next shapes lie above the previous ones."""
        self.layer += 1
        return self

    def poly(self, color, points, out=True):
        """out: the shape takes part in the black outline."""
        p = clean([tuple(q) for q in turn(points, self.tilt)], 1e-4)
        if area(p) < 0:
            p.reverse()
        near = -self.layer * STEP
        for part, _ in split(p):
            self.asset.hull("#" + color, [(x * UNIT, near + d, y * UNIT) for x, y in part for d in (0, THICK)])
            if out:
                edge = [(x + EDGE * math.cos(math.pi * i / 6), y + EDGE * math.sin(math.pi * i / 6)) for x, y in part for i in range(12)]
                self.asset.hull("#" + K, [(x * UNIT, d, y * UNIT) for x, y in edge for d in (0, THICK)])

    def oval(self, color, x, y, rx, ry=None, out=True, tilt=0, n=28):
        self.poly(color, oval(x, y, rx, ry, n, tilt), out)

    def rect(self, color, x0, y0, x1, y1, r=0, out=True):
        self.poly(color, rounded(x0, y0, x1, y1, r) if r else [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], out)

    def line(self, color, points, width, out=True):
        """Round pen."""
        r = width / 2
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            if math.dist((x0, y0), (x1, y1)) < 1e-6:
                continue
            a = math.degrees(math.atan2(y1 - y0, x1 - x0))
            cap = lambda x, y, s: [(x + r * math.cos(math.radians(a + s + 22.5 * i)), y + r * math.sin(math.radians(a + s + 22.5 * i))) for i in range(9)]
            self.poly(color, cap(x1, y1, -90) + cap(x0, y0, 90), out)

    def arc(self, color, x, y, r, width, a0=0, a1=360, out=True, ry=None, tilt=0, n=None):
        """Part of a ring; angles run counter-clockwise from the right."""
        n = n or max(3, round(abs(a1 - a0) / 15))
        ry = r if ry is None else ry
        at = lambda t, k: (k_x(r, k) * math.cos(t), k_x(ry, k) * math.sin(t))
        k_x = lambda q, k: q + k * width / 2
        for i in range(n):
            t0, t1 = (math.radians(a0 + (a1 - a0) * j / n) for j in (i, i + 1))
            self.poly(color, turn([at(t0, -1), at(t0, 1), at(t1, 1), at(t1, -1)], tilt, x, y), out)


def star(outer, inner, n=5, start=0):
    return [((outer if i % 2 == 0 else inner) * math.sin(math.pi * i / n + start), (outer if i % 2 == 0 else inner) * math.cos(math.pi * i / n + start)) for i in range(2 * n)]


# ------------------------------------------------------------------ BUTTONS
@sticker
def Gear(a):
    teeth = []
    for i in range(8):
        teeth += [turn([p], -45 * i)[0] for p in ((-10, 32), (-7.5, 45), (7.5, 45), (10, 32))]
    a.poly(W, teeth)
    a.up().oval(SHADE, 0, 0, 22, out=False)
    a.up().oval(K, 0, 0, 14, out=False)


@sticker
def Note(a):
    a.line(W, [(-16, -24), (-16, 30), (28, 38), (28, -14)], 9)
    a.poly(W, [(-16, 34), (28, 42), (28, 26), (-16, 18)])
    a.oval(W, -24, -27, 13, 10.5, tilt=15)
    a.oval(W, 20, -18, 13, 10.5, tilt=15)


@sticker
def Speaker(a):
    a.poly(W, [(-42, 14), (-24, 14), (0, 36), (0, -36), (-24, -14), (-42, -14)])
    a.arc(W, 0, 0, 18, 8, -50, 50)
    a.arc(W, 0, 0, 36, 8, -50, 50)


@sticker
def Globe(a):
    a.oval("3FA9FF", 0, 0, 40)
    a.up()
    a.arc(W, 0, 0, 38, 5, 0, 360, False)
    a.arc(W, 0, 0, 17, 5, 0, 360, False, ry=38)
    a.line(W, [(-37, 0), (37, 0)], 5, False)
    for s in (1, -1):
        a.line(W, [(-31, s * 21), (31, s * 21)], 5, False)


# ------------------------------------------------------------------ TABS
@sticker
def Tag(a):
    a.tilt = 45
    a.poly("F03A48", [(-19, -46), (19, -46), (19, 22), (6, 40), (-6, 40), (-19, 22)])
    a.up().oval(K, 0, 24, 6.5, out=False, n=16)
    a.line(W, [(-9, -34), (9, 4)], 6, False)
    a.oval(W, -8, -4, 6.5, out=False, n=16)
    a.oval(W, 8, -26, 6.5, out=False, n=16)


@sticker
def Lock(a):
    a.line("B9C6E6", curve((-19, 0), (-20, 12), (-19, 20), (-17, 38), (0, 38), (17, 38), (19, 20), (20, 12), (19, 0), n=5), 11)
    a.up().rect("FFC928", -33, -41, 33, 5, 8)
    a.up().rect("F59A1B", -33, -41, 33, -31, 6, False)
    a.oval(K, 0, -13, 7.5, out=False)
    a.poly(K, [(-3.5, -13), (3.5, -13), (5, -29), (-5, -29)], False)


@sticker
def Bolt(a):
    a.poly("FFD23C", [(12, 46), (-28, -5), (-5, -5), (-13, -46), (29, 9), (6, 9)])
    a.up().poly("FFF0A0", [(6, 33), (-16, 1), (0, 1), (8, 14)], False)


@sticker
def Star(a):
    a.poly("FFC928", star(46, 21))
    a.up()
    for i in range(0, 10, 2):  # the lit half of every ray
        p = star(46, 21)
        a.poly("FFE98C", [(0, 0), p[i - 1], p[i]], False)


@sticker
def Check(a):
    a.line("5BEA3F", [(-31, 0), (-9, -23), (33, 25)], 19)


@sticker
def Up(a):
    a.poly(W, [(0, 45), (42, 3), (19, 3), (19, -42), (-19, -42), (-19, 3), (-42, 3)])
    a.up().poly(SHADE, [(19, 3), (19, -42), (7, -42), (7, 3), (7, 38), (42, 3)], False)


@sticker
def Hand(a):
    a.line(W, [(-20, -8), (-31, 6)], 15)
    a.rect(W, -20, -34, 30, 6, 12)
    a.line(W, [(-8, -4), (-8, 37)], 18)
    for x, y in ((8, 7), (19, 4)):
        a.line(W, [(x, -10), (x, y)], 13)
    a.up()
    for x, y in ((1.5, 2), (13.5, 1)):
        a.line(SHADE, [(x, -12), (x, y)], 3.5, False)
    a.rect("FF4B4B", -16, -46, 26, -31, 4)


@sticker
def Gauge(a):
    a.poly(W, [(43 * math.cos(math.radians(t)), 43 * math.sin(math.radians(t)) - 12) for t in range(-18, 199, 12)])
    a.up()
    for color, a0, a1 in (("5BEA3F", 128, 198), ("FFD23C", 58, 128), ("F03A48", -18, 58)):
        a.arc(color, 0, -12, 34, 12, a0, a1, False)
    a.up().poly("26304F", turn([(-5, -4), (5, -4), (1.5, 31), (-1.5, 31)], -38, 0, -12), False)
    a.oval("26304F", 0, -12, 7, out=False)


@sticker
def Clock(a):
    a.oval(W, 0, 0, 40)
    a.up().arc("3FA9FF", 0, 0, 36, 8, 0, 360, False)
    a.line("26304F", [(0, 22), (0, 0), (13, -9)], 7, False)


@sticker
def Wrench(a):
    a.tilt = -45
    a.rect("C9D3E8", -9, -44, 9, 18, 9)
    a.poly("C9D3E8", [(-22, 44), (-22, 22), (-10, 8), (10, 8), (22, 22), (22, 44), (9, 36), (9, 24), (-9, 24), (-9, 36)])
    a.up().rect(W, -5, -34, 0, 6, 2, False)
    a.oval(K, 0, -34, 4.5, out=False, n=14)


# ------------------------------------------------------------------ SETTINGS
@sticker
def Note(a):
    a.line(W, [(-16, -24), (-16, 30), (28, 38), (28, -14)], 9)
    a.poly(W, [(-16, 34), (28, 42), (28, 26), (-16, 18)])
    a.oval(W, -24, -27, 13, 10.5, tilt=15)
    a.oval(W, 20, -18, 13, 10.5, tilt=15)


@sticker
def Shake(a):
    a.tilt = 14
    a.rect("26304F", -17, -33, 17, 33, 5)
    a.up().rect("6FE4FF", -12, -25, 12, 26, 2, False)
    a.tilt = 0
    for s in (1, -1):
        a.line(W, [(s * 33, 16), (s * 39, 0), (s * 33, -16)], 7)


@sticker
def Screen(a):
    a.rect("7C93C9", -7, -36, 7, -20)
    a.rect("7C93C9", -22, -43, 22, -33, 4)
    a.up().rect("26304F", -43, -22, 43, 40, 6)
    a.up().rect("6FE4FF", -36, -15, 36, 33, 3, False)
    a.up().poly("5BEA3F", [(-36, -15), (-14, 12), (0, -4), (14, 9), (36, -15)], False)
    a.oval("FFE95C", 20, 20, 6.5, out=False, n=16)


@sticker
def Coin(a):
    """Money of the city: a coin with a kite."""
    a.oval("D98A1E", 0, 0, 42)
    a.up().oval("FFC93D", 0, 0, 35, out=False)
    a.up().poly("B96A2C", [(0, 26), (17, 4), (0, -26), (-17, 4)], False)
    a.up().poly("FFF1B8", [(0, 20), (12, 4), (0, 4)], False)
    a.poly("FFF1B8", [(0, 4), (-12, 4), (0, -19)], False)


@sticker
def Taxi(a):
    a.line(W, curve((0, -14), (10, -26), (0, -32), (-12, -38), (-4, -46), n=5), 5)
    a.poly("FFC53D", [(0, 46), (32, 14), (0, -20), (-32, 14)])
    a.up().poly("FFE79A", [(0, 38), (0, 14), (-25, 14)], False)
    a.poly("E8912A", [(0, -13), (0, 14), (25, 14)], False)
    a.poly("5B3FA0", [(-5, 20), (5, 20), (5, 8), (-5, 8)], False)


@sticker
def Box(a):
    a.poly("D9A66A", [(-38, 20), (0, 38), (38, 20), (38, -22), (0, -40), (-38, -22)])
    a.up().poly("B98247", [(0, 2), (38, 20), (38, -22), (0, -40)], False)
    a.poly("F0C690", [(-38, 20), (0, 38), (38, 20), (0, 2)], False)
    a.up().poly("2B7F86", [(-24, 26.6), (-14, 31.4), (24, 13.4), (14, 8.6)], False)
    a.poly("2B7F86", [(14, 8.6), (24, 13.4), (24, -2), (14, -7)], False)


@sticker
def Siren(a):
    a.rect("3A4256", -36, -36, 36, -20, 5)
    a.poly("8A5BE8", curve((-24, -20), (-26, 20), (0, 20), (26, 20), (24, -20), n=8))
    a.up().poly("C9A8FF", curve((-15, -14), (-16, 11), (-3, 11), (-9, 0), (-8, -14), n=5), False)
    for t in (-52, 0, 52):
        a.line("FFC53D", [turn([(0, 30)], t, 0, -4)[0], turn([(0, 44)], t, 0, -4)[0]], 7)


@sticker
def Car(a):
    a.poly("2FA7A0", [(-46, -18), (-46, 4), (-32, 8), (-18, 28), (16, 28), (30, 8), (46, 2), (46, -18)])
    a.up().poly("D7F4F2", [(-24, 9), (-14, 22), (-2, 22), (-2, 9)], False)
    a.poly("D7F4F2", [(4, 9), (4, 22), (13, 22), (22, 9)], False)
    a.oval("262D3A", -25, -18, 13)
    a.oval("262D3A", 25, -18, 13)
    a.up().oval("D9DFEA", -25, -18, 6, out=False)
    a.oval("D9DFEA", 25, -18, 6, out=False)


@sticker
def Drift(a):
    a.line("F4F1EA", curve((-30, -42), (-26, 0), (4, 6), (30, 12), (32, 42), n=8), 9)
    a.line("FFC53D", curve((-8, -42), (-4, -16), (18, -12), (44, -8), (44, 14), n=8), 9)


@sticker
def Door(a):
    a.poly("2FA7A0", [(-32, -42), (-32, 12), (-10, 42), (32, 42), (32, -42)])
    a.up().poly("D7F4F2", [(-22, 10), (-5, 33), (22, 33), (22, 10)], False)
    a.line("F4F1EA", [(6, -6), (22, -6)], 6, False)


@sticker
def Paint(a):
    a.poly("E4572E", curve((0, 44), (34, 2), (30, -16), (24, -40), (0, -40), (-24, -40), (-30, -16), (-34, 2), (0, 44), n=8)[:-1])
    a.up().poly("FFB199", curve((-18, -12), (-20, -28), (-6, -31), (-12, -22), (-10, -10), (-14, -4), (-18, -12), n=5)[:-1], False)


@sticker
def Flag(a):
    a.line("8A5E3C", [(-26, -44), (-26, 40)], 8)
    a.poly("FFC53D", [(-20, 40), (36, 22), (-20, 2)])
