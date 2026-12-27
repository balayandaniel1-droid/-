"""The sky of open space: a faceted dome with nebulae and stars, radius 100, seen from its middle.
It is cut into two models of two parts each. Every part reaches all around the camera: the engine hides
far parts on weak phones, and something that surrounds the camera is never far."""
import math
import random
import numpy as np
from mathutils import Matrix, Vector, noise
from kit import at

SKIES = {}
RADIUS = 100


def sphere(steps):
    """Triangles of an icosphere in double precision."""
    t = (1 + 5 ** .5) / 2
    v = [np.array(p) / math.hypot(1, t) for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
         (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    tris = [tuple(v[i] for i in q) for q in f]
    unit = lambda p: p / np.linalg.norm(p)
    for _ in range(steps):
        tris = [q for a, b, c in tris for ab, bc, ca in [(unit(a + b), unit(b + c), unit(c + a))] for q in ((a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca))]
    return tris


def mix(a, b, t):
    t = min(max(t, 0), 1)
    return [x + (y - x) * t for x, y in zip(a, b)]


def rgb(h):
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def cloud(n, size, shift, low, high):
    """0..1: how thick a nebula is in the direction n."""
    f = noise.fractal(Vector(n) * size + Vector(shift), 1.1, 2.1, 3, noise_basis="PERLIN_ORIGINAL")
    return min(max((f - low) / (high - low), 0), 1)


BAND = Vector((.35, -.25, 1)).normalized()


def shade(n, rnd):
    d = Vector(n)
    c = mix(rgb("0B0E30"), rgb("1A1750"), .5 + .5 * d.z)
    band = math.exp(-(d.dot(BAND) / .34) ** 2)  # a milky way around the sky
    c = mix(c, rgb("2C2A86"), band * .75)
    c = mix(c, rgb("1F6FC4"), cloud(n, 1.5, (7, 1, 3), .0, .75) * .75)
    c = mix(c, rgb("6A35C8"), cloud(n, 1.7, (1, 9, 5), -.05, .65) * (.45 + .5 * band))
    c = mix(c, rgb("D04AB4"), cloud(n, 2.1, (4, 2, 8), .1, .8) * (.35 + .6 * band))
    c = mix(c, rgb("FF9AC8"), cloud(n, 2.6, (4, 2, 8), .4, 1) * band * .7)
    k = .84 * (1 + rnd.uniform(-.09, .09))
    return "*" + "".join(f"{round(min(max(x * k, 0), 255)):02X}" for x in c)


def dome(part):
    rnd = random.Random(3)
    tris = sphere(3)

    def build(a):
        for i, tri in enumerate(tris):
            zone = (i * 7 + i // 4) % 4
            n = sum(tri)
            n = n / np.linalg.norm(n)
            colour = shade(n, rnd)
            if zone // 2 != part:
                continue
            a.zone = zone % 2
            # axes of the facet: along its longest edge, to its tip, outwards
            k = max(range(3), key=lambda j: round(np.linalg.norm(tri[(j + 1) % 3] - tri[j]), 9))
            p, q, tip = (tri[(k + j) % 3] * RADIUS for j in range(3))
            x = (q - p) / np.linalg.norm(q - p)
            out = np.cross(x, tip - p)
            out /= np.linalg.norm(out)
            y = np.cross(out, x)
            base, high = np.linalg.norm(q - p), (tip - p) @ y
            t = round((tip - p) @ x / base, 5)
            out = out if out @ n > 0 else -out
            m = np.eye(4)
            m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = x, y, out, p
            # neighbours do not touch: joining them would cost thousands of triangles
            put = lambda u, v: ((u - (1 + t) / 3) * .998 * base + (1 + t) / 3 * base, (v - 1 / 3) * .998 * high + high / 3)
            pts = [(*put(u, v), 0) for u, v in ((0, 0), (1, 0), (t, 1))] + [(*put((1 + t) / 3, 1 / 3), 3)]
            a.hull(colour, pts, Matrix(m.tolist()))
        stars(a, part)
        if part == 0:  # a dark room behind the hair-thin gaps
            a.zone = 2
            for turn in ((0, 0), (90, 0), (180, 0), (270, 0), (0, 90), (0, -90)):
                a.box("*241F62", 212, 212, 1, at(rx=turn[0], ry=turn[1]) @ at(z=105), 0)
    return build


def stars(a, part):
    rnd = random.Random(11 + part)
    for i in range(120):
        z, w = rnd.uniform(-1, 1), rnd.uniform(0, 2 * math.pi)
        r = math.sqrt(1 - z * z)
        d = Vector((r * math.cos(w), r * math.sin(w), z))
        if abs(d.dot(BAND)) > .45 and i % 3:
            continue
        turn = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        a.zone = i % 2
        colour = "*" + rnd.choice(["FFFFFF", "FFFFFF", "DCE6FF", "FFE6C8", "BFEFFF", "FFD0F0"])
        big = i % 12 == 0
        s = rnd.uniform(.9, 1.5) if big else rnd.uniform(.22, .5)
        m = at(*(d * 97)) @ turn @ at(rz=rnd.uniform(0, 90))
        if big:  # four rays
            for x, y in ((s, s * .2), (s * .2, s)):
                a.hull(colour, [(x, 0, 0), (-x, 0, 0), (0, y, 0), (0, -y, 0), (0, 0, .3), (0, 0, -.3)], m)
        else:
            a.hull(colour, [(s, 0, 0), (-s, 0, 0), (0, s, 0), (0, -s, 0), (0, 0, .2), (0, 0, -.2)], m)


# ------------------------------------------------------------------ THE SKY ABOVE THE CLOUDS
# Rings of one colour each, from the ground to the zenith. The game paints them from bright blue to black while the
# rocket climbs (client/World/Atmosphere); the red of a ring is ten times its number.
BANDS = [-90, -46, -28, -19, -13, -8.5, -5, -2.5, 0, 2, 4, 6.5, 9.5, 13, 17, 22, 28, 35, 43, 52, 63, 75, 90]


def air(a):
    for i, (low, high) in enumerate(zip(BANDS, BANDS[1:])):
        a.zone = i
        colour = f"*{(i + 1) * 10:02X}0000"
        # the odd rings lie behind the edges of the even ones
        r, more = (RADIUS + 2.4, .35) if i % 2 else (RADIUS, 0)
        w0, w1 = (math.radians(min(max(w, -90), 90)) for w in (low - more, high + more))
        a.revolve(colour, [(max(q * math.cos(w), 0), q * math.sin(w)) for w, q in ((w0, r), (w0, r + 1.6), (w1, r + 1.6), (w1, r))], 28, angle=1)
        # a grain on the other side keeps the middle of every ring at the camera, see above
        w = -(w0 + w1) / 2
        a.box(colour, .4, .4, .4, at((RADIUS + 7) * math.cos(w), 0, (RADIUS + 7) * math.sin(w)), 0)


def night(a):
    for part in (0, 1):
        stars(a, part)


SKIES["SkySpace1"] = (dome(0), None)
SKIES["SkySpace2"] = (dome(1), None)
SKIES["SkyAir"] = (air, None)
SKIES["SkyStars"] = (night, None)
