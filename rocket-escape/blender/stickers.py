"""Flat icons of the interface: bright shapes with a thick black outline, like stickers.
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
def Cart(a):
    a.line(W, [(-44, 30), (-33, 30), (-20, -13), (32, -13)], 8)
    a.poly(W, [(-30, 21), (43, 21), (34, -13), (-20, -13)])
    a.oval(W, -11, -32, 9)
    a.oval(W, 24, -32, 9)
    a.up()
    for x0, x1 in ((-10, -7), (8, 7), (26, 21)):
        a.line(SHADE, [(x0, 13), (x1, -5)], 5, False)


@sticker
def Up(a):
    a.poly(W, [(0, 45), (42, 3), (19, 3), (19, -42), (-19, -42), (-19, 3), (-42, 3)])
    a.up().poly(SHADE, [(19, 3), (19, -42), (7, -42), (7, 3), (7, 38), (42, 3)], False)


@sticker
def Down(a):
    a.poly(W, [(0, -45), (42, -3), (19, -3), (19, 42), (-19, 42), (-19, -3), (-42, -3)])


@sticker
def Paw(a):
    pad = mirror(curve((0, 9), (14, 9), (22, -8), (34, -20), (28, -33), (20, -42), (8, -34), (4, -31), (0, -31)))
    a.poly(W, pad)
    for x, y, rx, ry, tilt in ((-35, 7, 9.5, 13, 24), (-13, 29, 10.5, 14.5, 8), (13, 29, 10.5, 14.5, -8), (35, 7, 9.5, 13, -24)):
        a.oval(W, x, y, rx, ry, tilt=tilt, n=20)


@sticker
def Scroll(a):
    a.rect(W, -30, -41, 30, 41, 7)
    a.up()
    for y in (22, 0, -22):
        a.line("3FD24A", [(-21, y), (-16, y - 6), (-8, y + 6)], 5, False)
        a.line("A9B8DC", [(3, y), (20, y)], 6, False)


@sticker
def Planet(a):
    a.arc(W, 0, 0, 44, 9, 20, 160, ry=15, tilt=-20)
    a.up().oval(W, 0, 0, 27)
    a.up()
    for y0, y1 in ((19, 12), (-15, -21)):
        x0, x1 = math.sqrt(729 - y0 * y0), math.sqrt(729 - y1 * y1)
        a.poly(SHADE, turn([(-x0, y0), (x0, y0), (x1, y1), (-x1, y1)], -20), False)
    a.up().arc(K, 0, 0, 44, 20, 172, 368, False, ry=15, tilt=-20)
    a.up().arc(W, 0, 0, 44, 9, 158, 382, ry=15, tilt=-20)


@sticker
def Rocket(a):
    a.tilt = -38
    a.poly("FF9A1F", [(-9, -26), (9, -26), (5, -40), (0, -50), (-5, -40)])
    a.poly("F23B3B", curve((-13, -4), (-30, -12), (-29, -34), (-20, -28), (-11, -25)))
    a.poly("F23B3B", curve((13, -4), (30, -12), (29, -34), (20, -28), (11, -25)))
    a.up().poly(W, mirror(curve((0, 48), (17, 32), (17, 6), (17, -14), (10, -27)) + [(0, -27)]))
    a.up().poly("F23B3B", mirror(curve((0, 48), (11, 38), (14.7, 23)) + [(0, 23)]), False)
    a.poly(SHADE, [(8, 17), (16.7, 17), (17, 6), (15.6, -12), (10, -27), (4, -27), (8, -10)], False)
    a.poly("FFE14D", [(-4.5, -30), (4.5, -30), (0, -41)], False)
    a.up().oval("1B4F9C", 0, 7, 10.5, out=False)
    a.up().oval("6FE4FF", 0, 7, 7, out=False)


@sticker
def Home(a):
    a.rect("F23B3B", 16, 14, 27, 38)
    a.poly(W, [(-29, 2), (0, 33), (29, 2), (29, -40), (-29, -40)])
    a.up().line("F23B3B", [(-41, -2), (0, 35), (41, -2)], 11)
    a.rect("7C93C9", -9, -40, 9, -12, 4, False)


@sticker
def Gear(a):
    teeth = []
    for i in range(8):
        teeth += [turn([p], -45 * i)[0] for p in ((-10, 32), (-7.5, 45), (7.5, 45), (10, 32))]
    a.poly(W, teeth)
    a.up().oval(SHADE, 0, 0, 22, out=False)
    a.up().oval(K, 0, 0, 14, out=False)


@sticker
def Gift(a):
    for s in (1, -1):
        a.poly("FFC928", [(s * x, y) for x, y in curve((0, 25), (6, 48), (22, 46), (38, 44), (30, 30), (24, 24), (0, 25))])
    a.rect("F03A48", -32, -41, 32, 10, 4)
    a.up().rect("FF6470", -39, 7, 39, 26, 4)
    for s in (1, -1):
        a.poly(K, [(s * x, y) for x, y in curve((9, 30), (12, 41), (21, 39), (28, 37), (22, 32), (17, 29), (9, 30))], False)
    a.up().rect("FFC928", -8, -41, 8, 26, 0, False)
    a.rect("C4243A", 8, 1, 32, 7, 0, False)
    a.rect("C4243A", -32, 1, -8, 7, 0, False)


@sticker
def Star(a):
    a.poly("FFC928", star(46, 21))
    a.up()
    for i in range(0, 10, 2):  # the lit half of every ray
        p = star(46, 21)
        a.poly("FFE98C", [(0, 0), p[i - 1], p[i]], False)


@sticker
def Trophy(a):
    for s in (1, -1):
        a.arc("F59A1B", s * 27, 17, 13, 8, -90 if s > 0 else 90, 90 if s > 0 else 270)
    a.rect("F59A1B", -6, -25, 6, -5)
    a.rect("A9552B", -22, -42, 22, -27, 4)
    a.up().poly("FFC928", mirror(curve((0, 39), (15, 39), (28, 39), (28, 6), (11, -8), (6, -11), (0, -11))))
    a.up().poly("FFE98C", [(-23, 35), (-13, 35), (-12, 4), (-19, 12)], False)
    a.poly("FFF6D0", [(x, y + 16) for x, y in star(13, 6)], False)


@sticker
def Lock(a):
    a.line("B9C6E6", curve((-19, 0), (-20, 12), (-19, 20), (-17, 38), (0, 38), (17, 38), (19, 20), (20, 12), (19, 0), n=5), 11)
    a.up().rect("FFC928", -33, -41, 33, 5, 8)
    a.up().rect("F59A1B", -33, -41, 33, -31, 6, False)
    a.oval(K, 0, -13, 7.5, out=False)
    a.poly(K, [(-3.5, -13), (3.5, -13), (5, -29), (-5, -29)], False)


@sticker
def Check(a):
    a.line("5BEA3F", [(-31, 0), (-9, -23), (33, 25)], 19)


@sticker
def Cross(a):
    a.line("FF4B4B", [(-26, -26), (26, 26)], 19)
    a.line("FF4B4B", [(-26, 26), (26, -26)], 19)


@sticker
def Rebirth(a):
    for k in (0, 180):
        a.tilt = k
        a.arc("5BEA3F", 0, 0, 30, 13, 38, 156)
        a.poly("5BEA3F", turn([(-18, 0), (18, 0), (0, -25)], 34, 24.5, 18.5))
        a.up()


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
def People(a):
    a.oval("6FC4FF", -20, 15, 14)
    a.poly("6FC4FF", [(-20 + x, y) for x, y in mirror(curve((0, -4), (24, -4), (24, -36)) + [(0, -36)])])
    a.up().up().oval(W, 13, 9, 17)
    a.poly(W, [(13 + x, y) for x, y in mirror(curve((0, -13), (29, -13), (29, -42)) + [(0, -42)])])


# ------------------------------------------------------------------ CURRENCIES
@sticker
def Coin(a):
    a.oval("F08C12", 0, 0, 42)
    a.up().oval("FFC21F", 0, 0, 36, out=False)
    a.up().oval("FFDF57", 0, 1.5, 30, out=False)
    a.up().poly("F08C12", star(22, 10), False)
    a.up().poly("FFC21F", [(x, y + 1.5) for x, y in star(15, 7)], False)
    a.arc("FFF9D8", 0, 1.5, 28, 5, 112, 160, False)


@sticker
def Gem(a):
    p = {"tl": (-25, 31), "tr": (25, 31), "l": (-45, 7), "r": (45, 7), "ml": (-19, 7), "mr": (19, 7), "t": (0, 31), "b": (0, -42)}
    a.poly("25C8FF", [p[k] for k in ("tl", "tr", "r", "b", "l")])
    a.up()
    for color, keys in (("9CF5FF", ("tl", "t", "ml")), ("62E6FF", ("tl", "ml", "l")), ("E2FDFF", ("t", "mr", "ml")), ("62E6FF", ("t", "tr", "mr")),
                        ("18A8F0", ("tr", "r", "mr")), ("35D4FF", ("l", "ml", "b")), ("0F8AE0", ("mr", "r", "b"))):
        a.poly(color, [p[k] for k in keys], False)


@sticker
def Flask(a):
    glass = mirror(curve((0, 40), (6, 40), (11, 40)) + [(11, 14)] + curve((11, 14), (24, -8), (33, -26), (38, -41), (22, -42), (11, -42), (0, -42)))
    a.poly("DDF6FF", glass)
    a.up().poly("4BE05A", mirror([(0, -4), (19, -4)] + curve((19, -4), (26, -15), (30, -26), (34, -38), (21, -38), (11, -38), (0, -38))), False)
    a.rect("A9B8DC", -16, 34, 16, 44, 4)
    a.up().poly("9BFF8E", mirror(curve((0, -8), (9, -8), (18, -4)) + [(0, -1)]), False)
    for x, y, r in ((-9, -20, 5.5), (7, -27, 4), (6, -13, 3)):
        a.oval("D6FFC9", x, y, r, out=False, n=14)
    a.line(W, [(-5, 27), (-5, 10)], 5, False)


# ------------------------------------------------------------------ ROCKET PARTS
@sticker
def Flame(a):
    a.poly("FF5A1F", curve((2, 46), (10, 28), (24, 14), (38, -2), (30, -24), (22, -42), (0, -42), (-22, -42), (-31, -22), (-36, -2), (-22, 12), (-18, 2), (-12, 0), (-14, 24), (2, 46), n=6))
    a.up().poly("FFA51F", curve((3, 18), (8, 6), (15, -4), (24, -16), (16, -29), (10, -36), (0, -36), (-12, -36), (-18, -26), (-22, -14), (-9, -6), (-2, 2), (3, 18), n=6), False)
    a.up().poly("FFE95C", curve((1, -4), (12, -14), (9, -26), (5, -33), (0, -33), (-7, -33), (-9, -26), (-12, -16), (1, -4), n=5), False)


@sticker
def Bolt(a):
    a.poly("FFD23C", [(12, 46), (-28, -5), (-5, -5), (-13, -46), (29, 9), (6, 9)])
    a.up().poly("FFF0A0", [(6, 33), (-16, 1), (0, 1), (8, 14)], False)


@sticker
def Fuel(a):
    a.line("C4243A", [(-20, 30), (4, 30)], 10)
    a.poly("FFC928", [(14, 24), (28, 24), (37, 36), (27, 44)])
    a.up().rect("F03A48", -33, -42, 33, 25, 8)
    a.up().rect("FF7A80", -27, 14, 24, 19, 2, False)
    a.poly(W, mirror(curve((0, 9), (15, -9), (14, -18), (13, -30), (0, -30))), False)
    a.up().poly("FF9A1F", mirror(curve((0, -4), (8, -13), (7, -19), (6, -25), (0, -25))), False)


@sticker
def Magnet(a):
    a.arc("F03A48", 0, -9, 25, 20, 180, 360)
    for s in (1, -1):
        x = s * 25
        a.rect("F03A48", x - 10, -10, x + 10, 16)
        a.rect("E8EEFB", x - 10, 16, x + 10, 34)
    a.up().arc("FF8A8A", 0, -9, 29, 5, 195, 300, False)


@sticker
def Shield(a):
    shape = mirror(curve((0, 44), (15, 34), (35, 33), (38, -22), (0, -45)))
    a.poly("3FA9FF", shape)
    a.up().poly("8FDCFF", [q for q in shape if q[0] <= 1e-6], False)
    a.up().poly(W, [(x, y + 2) for x, y in star(19, 8.5)], False)


@sticker
def Peak(a):
    a.poly("7C8FC4", [(-46, -34), (-14, 26), (4, -4), (16, 14), (46, -34)])
    a.up().poly(W, [(-14, 26), (-25, 5), (-17, 9), (-12, 3), (-6, 9), (-2, 6)], False)
    a.poly(W, [(16, 14), (9, 3.5), (14, 6), (18, 2), (24, 1.5)], False)
    a.poly("5B6DA6", [(-14, -34), (6, -10), (14, -34)], False)


@sticker
def Gauge(a):
    a.poly(W, [(43 * math.cos(math.radians(t)), 43 * math.sin(math.radians(t)) - 12) for t in range(-18, 199, 12)])
    a.up()
    for color, a0, a1 in (("5BEA3F", 128, 198), ("FFD23C", 58, 128), ("F03A48", -18, 58)):
        a.arc(color, 0, -12, 34, 12, a0, a1, False)
    a.up().poly("26304F", turn([(-5, -4), (5, -4), (1.5, 31), (-1.5, 31)], -38, 0, -12), False)
    a.oval("26304F", 0, -12, 7, out=False)


@sticker
def Stick(a):
    a.rect("7C93C9", -34, -42, 34, -18, 8)
    a.line("B9C6E6", [(0, -20), (10, 12)], 10)
    a.up().oval("F03A48", 13, 21, 19)
    a.up().oval("FF9A9A", 7, 28, 6, out=False, n=16)
    a.oval("FFC928", -20, -29, 5.5, out=False, n=16)


@sticker
def Ring(a):
    a.arc("22B9FF", 0, 0, 38, 14, 0, 360, ry=27, tilt=-24)
    a.up().arc("A8F4FF", 0, 0, 38, 5, 0, 360, False, ry=27, tilt=-24)
    a.poly("FFE95C", [(x + 31, y + 27) for x, y in star(16, 5.5, 4)])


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
def Speaker(a):
    a.poly(W, [(-42, 14), (-24, 14), (0, 36), (0, -36), (-24, -14), (-42, -14)])
    a.arc(W, 0, 0, 18, 8, -50, 50)
    a.arc(W, 0, 0, 36, 8, -50, 50)


@sticker
def Spark(a):
    a.poly("FFD23C", [(x - 8, y - 6) for x, y in star(38, 11, 4)])
    a.poly("FFF0A0", [(x + 28, y + 27) for x, y in star(18, 6, 4)])
    a.poly("FFF0A0", [(x + 27, y - 31) for x, y in star(13, 4.5, 4)])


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
def Level(a):
    for y, color in ((0, "2FB336"), (24, "5BEA3F")):
        a.up().poly(color, [(0, y + 20), (40, y - 14), (40, y - 34), (0, y), (-40, y - 34), (-40, y - 14)])


@sticker
def Calendar(a):
    a.rect(W, -36, -41, 36, 30, 7)
    a.up().rect("F03A48", -36, 8, 36, 32, 7, False)
    a.rect("F03A48", -36, 8, 36, 18, 0, False)
    for x in (-18, 18):
        a.line("7C93C9", [(x, 24), (x, 40)], 8)
    a.up().poly("FFC928", [(x, y - 18) for x, y in star(20, 9)], False)


@sticker
def Medal(a):
    a.poly("3FA9FF", [(-30, 44), (-8, 44), (10, 6), (-12, 6)])
    a.poly("1F78E6", [(30, 44), (8, 44), (-10, 6), (12, 6)])
    a.up().oval("F59A1B", 0, -16, 27)
    a.up().oval("FFD23C", 0, -16, 20, out=False)
    a.up().poly("FFF6D0", [(x, y - 16) for x, y in star(13, 6)], False)


@sticker
def Crown(a):
    a.poly("FFC928", [(-42, 24), (-21, 4), (0, 36), (21, 4), (42, 24), (33, -32), (-33, -32)])
    a.up().rect("F59A1B", -33, -32, 33, -20, 0, False)
    for x, y in ((-42, 26), (0, 38), (42, 26)):
        a.oval("FFE98C", x, y, 5.5, n=16)
    a.oval("F03A48", 0, -4, 7, out=False, n=16)


@sticker
def Egg(a):
    shell = mirror(curve((0, 46), (17, 45), (27, 14), (36, -14), (27, -31), (16, -45), (0, -45)))
    a.poly(W, shell)
    a.up().poly("FF7FC4", [(-31.5, 2), (-21, 11), (-10.5, 2), (0, 11), (10.5, 2), (21, 11), (31.5, 2), (33, -9), (22, 0), (11, -9), (0, 0), (-11, -9), (-22, 0), (-33, -9)], False)
    for x, y, r, color in ((-9, 28, 6, "5FD36B"), (10, 23, 4.5, "4FB6FF"), (-14, -22, 6, "4FB6FF"), (4, -29, 5, "FFC928"), (18, -21, 6, "5FD36B")):
        a.oval(color, x, y, r, r, False, n=18)


@sticker
def Clover(a):
    a.line("2FA84A", [(3, -4), (9, -24), (22, -42)], 8)
    a.up()
    for i in range(4):
        leaf = mirror(curve((0, 2), (24, 16), (22, 33), (20, 46), (8, 43), (2, 41), (0, 36)))
        a.poly("46D160", turn(leaf, 90 * i + 45))
    a.up()
    for i in range(4):
        a.poly("86F28E", turn(mirror(curve((0, 10), (14, 20), (13, 30), (11, 37), (0, 30))), 90 * i + 45), False)


@sticker
def Bag(a):
    a.poly("F6B73C", mirror(curve((0, 20), (14, 20), (26, 4), (44, -24), (30, -38), (22, -43), (0, -43))))
    a.poly("F6B73C", mirror(curve((0, 24), (8, 24), (14, 34), (18, 44), (12, 45), (6, 38), (0, 43))))
    a.up().line("B0611A", [(-15, 20), (15, 20)], 8)
    a.oval("FFE27A", 0, -15, 17, 17, False)
    a.up().poly("C97A12", [(x, y - 15) for x, y in star(12, 5.4)], False)


# ------------------------------------------------------------------ ENCHANTMENTS
@sticker
def Wind(a):
    for color, width, out in (("7CF2C4", 11, True), ("E4FFF4", 4, False)):
        a.line(color, [(-42, 12), (14, 12)], width, out)
        a.arc(color, 14, 25, 13, width, -90, 150, out)
        a.line(color, [(-34, -6), (26, -6)], width, out)
        a.arc(color, 26, -18, 12, width, 90, -150, out)
        a.line(color, [(-24, -24), (0, -24)], width, out)
        a.arc(color, 0, -33, 9, width, 90, -140, out)
        a.up()


@sticker
def Snow(a):
    for color, width, out in (("6FD8FF", 11, True), ("EAFBFF", 5, False)):
        for i in range(6):
            t = 60 * i + 30
            a.line(color, turn([(0, 0), (42, 0)], t), width, out)
            a.line(color, turn([(23, 0), (34, 12)], t), width, out)
            a.line(color, turn([(23, 0), (34, -12)], t), width, out)
        a.up()


@sticker
def Skull(a):
    a.poly("A45BFF", mirror(curve((0, 44), (30, 44), (38, 16), (42, -2), (28, -14), (24, -18), (22, -38), (18, -42), (0, -42))))
    a.up().poly("C99BFF", curve((-26, 14), (-24, 34), (-4, 37), (-14, 26), (-26, 14)), False)
    a.up()
    for s in (1, -1):
        a.poly("190D33", [(s * x, y) for x, y in ((5, 2), (28, 14), (30, 0), (20, -9), (8, -7))], False)
        a.line("190D33", [(s * 7, -28), (s * 7, -42)], 4, False)
    a.poly("190D33", [(0, -8), (5, -17), (-5, -17)], False)
    a.up()
    for s in (1, -1):
        a.oval("FFFFFF", s * 18, 1, 4, out=False, n=14)


@sticker
def Sun(a):
    a.poly("FFB52E", star(47, 27, 10))
    a.up().oval("FFE36B", 0, 0, 25, out=False)
    a.up().oval("FFFBE0", -5, 6, 13, out=False)


@sticker
def Rainbow(a):
    for i, color in enumerate(("FF4D5E", "FF9A2B", "FFE23D", "4DE06A", "3DB8FF", "B061FF")):
        a.arc(color, 0, -22, 43 - 5.4 * i, 6, 0, 180, True, n=16)
    a.up()
    for s in (1, -1):
        for x, y, r in ((26, -24, 11), (38, -28, 9), (15, -29, 8)):
            a.oval(W, s * x, y, r, n=18)


@sticker
def Galaxy(a):
    a.oval("2B1B66", 0, 0, 43)
    a.up()
    arm = curve((4, 2), (24, 12), (22, -12), (18, -30), (-8, -33))
    for color, width in (("FF6BE8", 11), ("FFC4F6", 4)):
        for i in range(3):
            a.line(color, turn(arm, 120 * i), width, False)
        a.up()
    a.oval("FFFFFF", 0, 0, 9, out=False, n=20)
    for x, y, r in ((-28, 22, 7), (30, 14, 5), (14, -34, 5), (-32, -14, 4)):
        a.poly("7DF3FF", [(x + px, y + py) for px, py in star(r, r * .4, 4)], False)


@sticker
def Magic(a):
    a.line("5B3FC0", [(-36, -36), (8, 8)], 12)
    a.up().line("8F73F2", [(-37, -33), (-12, -8)], 4, False)
    a.line("FFC928", [(-2, -2), (8, 8)], 12, False)
    a.up().poly("FFE23D", [(x + 17, y + 17) for x, y in star(29, 12.5)])
    a.up().poly("FFFBD6", [(x + 17, y + 17) for x, y in star(15, 6.5)], False)
    for x, y, r in ((-24, 24, 13), (30, -26, 11), (-6, 42, 8)):
        a.poly("FF7BEA", [(x + px, y + py) for px, py in star(r, r * .36, 4)])


@sticker
def Robot(a):
    a.line("8C93A8", [(14, 26), (20, 40)], 5)
    a.oval("FFE95C", 21, 42, 6)
    for s in (1, -1):
        a.oval("3FA9FF", s * 40, -2, 8, 13)
    a.rect(W, -38, -34, 38, 28, 16)
    a.up().rect("10163A", -29, -22, 29, 18, 9, False)
    for s in (1, -1):
        a.up().oval("5CF0FF", s * 12, 2, 6.5, 9, out=False)
    a.line("5CF0FF", [(-8, -12), (0, -15), (8, -12)], 4, False)


@sticker
def Contract(a):
    a.rect("FFE3A6", -30, -42, 30, 38, 5)
    a.up().rect("B9783A", -36, 30, 36, 44, 7)
    for y, w in ((18, 20), (5, 20), (-8, 12)):
        a.line("8C6A3A", [(-20, y), (w, y)], 6, False)
    a.up().oval("F03A48", 15, -24, 13)
    a.up().poly("FFD23C", [(x + 15, y - 24) for x, y in star(8, 3.6)], False)
