"""The twenty-four far worlds: every one has its own colours, creatures, eggs, plants, planet and ground.
A theme repaints drawings of the first worlds and adds parts to them; what only this world has is drawn in titans*.py and landmarks*.py."""
import colorsys
import math
import random
import numpy as np
from mathutils import Vector
from kit import Asset, at, look, rot
from pets import RAW, blade, both, cluster, fit, flame, gem, wing
from eggs import EGGS
from lands import LANDS, crystal, golden, ice, mars, moon
from props import PROPS

# main, second, grey: colours from dark to light; glow: eyes, runes, lights; ground: dark to light
THEMES = {
    "Toxic": dict(main="1E3B1C 3F7A26 7FC234 D2F56A", second="2C1B45 5B2F86 9150C4 CFA0F2", grey="14201A 45584A 8FA38C E4F2D4", glow="B6FF2E D25CFF", ground="22331F 3A5A2C 587C34 86A648"),
    "Candy": dict(main="8E2F63 E0559B FF93C6 FFDDEE", second="2E7F8C 45BFC4 8FE8DD E4FFF6", grey="5B3040 A77B84 EBCBC6 FFF8EF", glow="FF7AD9 FFF07A", ground="A4587E C47A9C D893B4 E6B4CB"),
    "Coral": dict(main="0C3B57 137A9B 36C1C9 B6F5E6", second="8F2F4A E85D6C FF9A7D FFE0B8", grey="152A3A 4D7387 A3C6CE F2FBF6", glow="4DFFE1 FF8AC2", ground="1C5A73 2F7F92 57A5A5 D9CFA0"),
    "Volcano": dict(main="1D1416 3B2B2C 6A4B44 A87A62", second="6A1410 C22E16 FF6A1F FFC04D", grey="120E10 393236 7B6E70 DCCFC8", glow="FF6A1F FFD23E", ground="221A1C 3A2C2C 55403A 7E5A48"),
    "Jungle": dict(main="123A22 1F6B37 45A24A B5DB6B", second="5A2F12 A85E1E E9A02E FFE27C", grey="1C2219 52604A 9DA88A EFF0DA", glow="7DFFB0 FFC93E", ground="1E4428 2F6636 4D8840 86AA55"),
    "Mecha": dict(main="1B2430 45566B 8499B0 D6E2EE", second="7A3410 D8621B FF9A3C FFD9A0", grey="12161D 3F4854 838E9C E8EEF5", glow="35E0FF FF7A2E", ground="2C3540 434F5D 606E7E 8C9AA8"),
    "Storm": dict(main="161C46 2D3F92 5A79D6 BAD0FF", second="4E3C0C B88A16 FFD23E FFF3B0", grey="171A2C 4B5273 939CC0 EEF1FF", glow="FFE93E 7CC8FF", ground="262C52 3C4676 58659A 8C9AC8"),
    "Shadow": dict(main="120E1E 2C2146 54407F 9C86C8", second="3F0D1E 8A1B3A D13A5C FF9FB0", grey="0C0A12 312C3E 736B87 DAD3E6", glow="FF3E6C B06BFF", ground="1A1528 2C2440 43385E 675A86"),
    "Cloud": dict(main="5C86B8 94BCE4 CFE6FA FFFFFF", second="A0701C E2AE3A FFD978 FFF6D6", grey="6C7C94 A6B5CA DDE6F0 FFFFFF", glow="FFE48A 8FE6FF", ground="7690B6 93ADCF AEC3DD CAD8E8"),
    "Ruby": dict(main="4A0A1C 9E1430 E33352 FF9AA6", second="4A3216 A87A34 E8BE66 FFF0C8", grey="1E1216 584048 A78A90 F7E8E8", glow="FF4D6A FFD27A", ground="3E1620 64222F 8C3744 B9606A"),
    "Neon": dict(main="0D1030 1E2470 3C46C4 8E9BFF", second="4A0C52 9E1CA6 F03CE0 FFA8F4", grey="0A0C18 23283E 545E86 D8E0FF", glow="2EF2FF FF3CE6", ground="10132C 1C2148 2C3370 4A55A6"),
    "Dragon": dict(main="4A160E 98301A D9602C FFB46A", second="16382E 2A7058 58B08A C0F0CE", grey="1E1713 564840 A08C7C F2E6D4", glow="FFB02E 5CFFB4", ground="4E2A1E 7A4229 A8633A D09860"),
    "Time": dict(main="3C2A14 86602A C99A48 F6DDA0", second="0E3E42 1E7C80 4CBDB8 BDF2E6", grey="2A251E 665C4C AA9E88 F8F1DE", glow="4DFFE6 FFC24D", ground="5A4A32 82704E AC9870 D6C8A0"),
    "Void": dict(main="0A0814 1D1738 40317A 8D78DA", second="1A0A2E 4C1A72 8E3AC0 E2A0FF", grey="07060E 262238 6A6488 E6E0FF", glow="F4F0FF A24DFF", ground="0E0C1C 1C1834 302A56 524A88"),
    "Sakura": dict(main="3A1426 8E2F55 E87DA6 FFD3E2", second="4A1512 A62A22 E0563C FFC79A", grey="2A2024 6E5560 B79DA8 FBEFF2", glow="FF9AC8 FFE08A", ground="6A4C58 946874 C08E9E E0B8C4"),
    "Pirate": dict(main="0E2E3A 1F5E6E 3FA0A8 B6E6DE", second="3A2212 7A4A22 C08A44 F4D89A", grey="221C18 5C5248 A29686 F2EAD8", glow="5CFFE0 FFC93E", ground="66503A 92744A BC9C64 DCC492"),
    "Spore": dict(main="1C1E4A 3E3F9E 7A78E0 C9C6FF", second="6A1424 C42E3E F0604A FFD9B8", grey="2A2230 6C5C74 B6A4BC F8F0F4", glow="7CF0FF FFB84D", ground="2A3450 3F4F74 5E7298 8FA0BE"),
    "Toy": dict(main="12408E 2468D8 4FA0FF CBE4FF", second="8E1A1A E0322E FF7A3C FFE05A", grey="3A3A44 7C7C8A C6C6D0 FFFFFF", glow="FFE93E 5CFF7A", ground="2F7A3A 448E4A 64AE5C 9CCA7A"),
    "Phantom": dict(main="0E2A2A 1E5A54 4FA890 C4F5DE", second="1A1C34 3A3E6A 6A70A8 BFC4EE", grey="141C20 45565C 8EA2A4 E6F4F0", glow="7CFFC8 B8C8FF", ground="1C2C30 2E4448 4A6466 7A9494"),
    "Olympus": dict(main="2A4A8E 4F7FD0 94BCF4 E6F2FF", second="8A5A10 D09A28 F4CC5C FFF4C4", grey="8A8278 BEB6AA E6E0D6 FFFFFF", glow="FFE27A 8FD4FF", ground="746E5E 968E7A B6AE98 D2CAB6"),
    "Circus": dict(main="3A1460 6A2AA8 A45CE8 E4C8FF", second="7A1020 D02238 FF5A52 FFE2B0", grey="2A1E30 6E5C78 BCA8C4 FFF6F0", glow="FFD23E FF5CD0", ground="4A2A5E 6A4280 926496 C49ACC"),
    "Aurora": dict(main="0C2440 1C5080 3FA0B8 B0F4E4", second="3A1458 7A2EA0 C85CD8 FFC4F0", grey="1A2636 52687E 9CB4C4 EEF8FC", glow="5CFFB0 E07CFF", ground="24405A 3C6280 6490AA A4C6D4"),
    "Quasar": dict(main="0A1436 1A3A8E 3C7CF0 C4E4FF", second="5A1A08 C24A0E FF9A2E FFF0B0", grey="10121E 3C4258 848CA6 EAF0FF", glow="FFF4C0 5CB8FF", ground="141C3C 24305E 3C4C86 6A7CB4"),
    "Origin": dict(main="3A2A6E 6A54C0 A894F4 ECE4FF", second="7A4A10 D08E2C FFCE66 FFF8DC", grey="4A4660 8E8AA8 CEC9E0 FFFFFF", glow="FFF0A0 B89CFF", ground="3A3468 564C8C 7A70B4 A89ED2"),
}


def rgb(text):
    return [int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def ramp(colours, k):
    stops = [rgb(c) for c in colours.split()]
    k = min(max(k, 0), 1) * (len(stops) - 1)
    i = min(int(k), len(stops) - 2)
    return "".join(f"{round((u + (v - u) * (k - i)) * 255):02X}" for u, v in zip(stops[i], stops[i + 1]))


def tint(world, flip=0, land=False):
    """Colour names of a drawing -> colours of a world. flip swaps the two families of colours."""
    theme, done = THEMES[world], {}
    glow = theme["glow"].split()

    def change(name):
        if name not in done:
            hx, material, clear = look(name)
            r, g, b = rgb(hx)
            h, s, _ = colorsys.rgb_to_hsv(r, g, b)
            light = .3 * r + .59 * g + .11 * b
            warm = h < .2 or h > .88
            if clear:
                done[name] = name
            elif land:
                done[name] = "#" + ramp(theme["ground"], (light - .28) / .6)
            elif material == "Neon":
                done[name] = "*" + glow[(warm + flip) % 2]
            else:
                family = "grey" if s < .24 else ("main", "second")[(warm + flip) % 2]
                done[name] = "#" + ramp(theme[family], (light - .08) / .84)
        return done[name]
    return change


# ---------------------------------------------------------------- parts that a creature of a far world gets
def surface(a):
    """Size of a drawing, the top of its head and the height of its back at a given y."""
    pts = np.concatenate([p.world() for g in a.groups.values() for p in g])
    lo, hi = pts.min(0), pts.max(0)
    middle = pts[abs(pts[:, 0]) < .16 * (hi[0] - lo[0])]
    head = middle[middle[:, 2] > middle[:, 2].max() * .9]  # not the tips of the wings
    head = Vector((0, head[:, 1].mean(), middle[:, 2].max()))

    def back(y):
        near = middle[abs(middle[:, 1] - y) < .09 * (hi[1] - lo[1])]
        return near[:, 2].max() if len(near) else None
    return lo, hi, head, back


def halo(a, s, glow):
    _, hi, head, _ = s
    r = .13 * hi[2] + .12
    a.torus(glow, r, .06 * r + .05, at(0, head.y, head.z + .07 * hi[2], rx=12), 18, 5, angle=1)


def crown(a, s, glow):
    _, hi, head, _ = s
    r = .085 * hi[2]
    with a.move(at(0, head.y, head.z - .03 * hi[2])):
        a.cyl("Gold", r, r * .7, None, 10, r2=r * 1.12, angle=1)
        for i, m in a.ring(5, r, 90):
            with m:
                a.cone("Gold", r * .34, r * 1.3, at(0, 0, r * .5), 4, 1)
                gem(a, glow, r * .2, at(r * .12, 0, r * .4), 1, 5)


def ridge(s, n):
    lo, hi, _, back = s
    for i in range(n):
        y = lo[1] + (hi[1] - lo[1]) * (.42 + .4 * i / max(n - 1, 1))
        z = back(y)
        if z and z > .3 * hi[2]:
            yield i, y, z, 1 - .5 * abs(i / max(n - 1, 1) - .3)


def spikes(a, s, glow):
    for i, y, z, k in ridge(s, 6):
        blade(a, "Gold" if i % 2 else "White", .2 * s[1][2] * k, .1 * s[1][2] * k, .07 * s[1][2] * k, at(0, y, z - .04 * s[1][2], rx=-28))


def crystals(a, s, glow):
    for i, y, z, k in ridge(s, 3):
        cluster(a, glow, at(0, y, z - .05 * s[1][2], rx=-20, rz=40 * i), 4, .055 * s[1][2] * k, .26 * s[1][2] * k, i, "White")


def fire(a, s, glow):
    for i, y, z, k in ridge(s, 5):
        flame(a, at(0, y, z - .05 * s[1][2], rx=-18), .07 * s[1][2] * k, .28 * s[1][2] * k, glow, "White")


def wings(a, s, glow):
    h = s[1][2]
    with a.move(at(0, (s[0][1] + s[1][1]) / 2 + .02 * h, 0, s=h / 6.5)):
        for _ in both(a):
            wing(a, "Dark", ["Red", "Orange"], [(4.4, 1.2, 7.4), (4.9, 1.6, 5.2), (3.8, 1.9, 3.4)], (2.3, .7, 6), (.5, .3, 4), (.8, 1.2, 2.8), .17)


def shards(a, s, glow):
    lo, hi, *_ = s
    r = .5 * max(hi[0] - lo[0], hi[1] - lo[1])
    for i, m in a.ring(6, r * .96, 20, hi[2] * .42):
        with m:
            gem(a, glow if i % 2 else "White", .05 * hi[2], at(0, (lo[1] + hi[1]) / 2 * (i % 2), .1 * hi[2] * (i % 3)), 2.1, 5)


def orbit(a, s, glow):
    lo, hi, *_ = s
    r = .5 * max(hi[0] - lo[0], hi[1] - lo[1])
    a.torus(glow, r, .035 * r, at(0, (lo[1] + hi[1]) / 2, hi[2] * .52, rx=16, ry=10), 26, 4, angle=1)


def petals(a, s, glow):
    lo, hi, *_ = s
    r = .5 * max(hi[0] - lo[0], hi[1] - lo[1])
    for i, m in a.ring(11, r * .92, 10, 0):
        with m:
            a.ball(("*FF9AC8", "#FFD3E2", "#E87DA6")[i % 3], .038 * hi[2], at(0, (lo[1] + hi[1]) / 2 * (i % 2), hi[2] * (.12 + .74 * (i * 5 % 11) / 11), rx=40 * i, ry=30, s=(1.7, 1, .35)), 1)
    for i, y, z, k in ridge(s, 4):  # blossoms on its back
        for j in range(5):
            a.ball("#FFD3E2" if i % 2 else "#E87DA6", .045 * hi[2] * k, at(.055 * hi[2] * k * math.cos(1.26 * j), y + .03 * hi[2], z + .055 * hi[2] * k * math.sin(1.26 * j)), 1, angle=1)
        a.ball(glow, .035 * hi[2] * k, at(0, y, z), 1)


def cannons(a, s, glow):
    h = s[1][2]
    for i, y, z, k in ridge(s, 2):
        for side in (1, -1):
            with a.move(at(side * .1 * h, y, z - .02 * h, rx=78, rz=side * 8)):
                a.cyl("#3A2212", .055 * h, .24 * h, None, 9, r2=.045 * h, angle=1)
                a.torus("Gold", .056 * h, .014 * h, at(z=.22 * h), 9, 4, angle=1)
                a.ball(glow, .036 * h, at(z=.24 * h), 1)


def caps(a, s, glow):
    h = s[1][2]
    for i, y, z, k in ridge(s, 5):
        with a.move(at((-1) ** i * .035 * h, y, z - .04 * h, ry=(-1) ** i * 16, s=h * .11 * k)):
            a.tube("White", [(0, 0, 0), (.1, 0, 1.2)], [.34, .26], 7, 1)
            a.dome(("#C42E3E", "#7A78E0", glow)[i % 3], 1.05, at(.1, 0, 1.1), 9, 3, .8, 1)
            for j in range(4):
                a.ball("White", .17, at(.1 + .72 * math.cos(1.57 * j), .72 * math.sin(1.57 * j), 1.55), 1)


def key(a, s, glow):
    lo, hi, _, back = s
    h = hi[2]
    y = lo[1] + (hi[1] - lo[1]) * .62
    z = back(y) or h * .7
    with a.move(at(0, y, z - .03 * h, rx=-26)):
        a.tube("Gold", [(0, 0, 0), (0, 0, .16 * h)], .022 * h, 7, 1)
        for side in (1, -1):
            a.torus("Gold", .062 * h, .02 * h, at(side * .07 * h, 0, .2 * h, rx=90), 12, 5, angle=1)
        a.ball(glow, .03 * h, at(z=.2 * h), 1)


def wisps(a, s, glow):
    lo, hi, *_ = s
    r = .5 * max(hi[0] - lo[0], hi[1] - lo[1])
    for i, m in a.ring(5, r * .95, 30, 0):
        with m:
            z, k = hi[2] * (.3 + .15 * i), .05 * hi[2]
            a.ball(glow, k, at(0, 0, z), 1, angle=1)
            a.tube(glow, [(0, 0, z), (.2 * k, 1.6 * k, z + .5 * k), (-.3 * k, 3 * k, z + 1.5 * k)], [k * .8, k * .5, .02], 5, 1)


def chains(a, s, glow):
    lo, hi, *_ = s
    r = .5 * max(hi[0] - lo[0], hi[1] - lo[1])
    with a.move(at(0, (lo[1] + hi[1]) / 2, hi[2] * .5, rx=20, ry=-14)):
        for i, m in a.ring(20, r * .92):
            with m:
                a.torus(("#8EA2A4", glow)[i % 5 == 0], .034 * hi[2], .011 * hi[2], at(rx=90 * (i % 2), rz=90), 7, 4, angle=1)


def laurel(a, s, glow):
    _, hi, head, _ = s
    r = .1 * hi[2]
    with a.move(at(0, head.y, head.z - .03 * hi[2], rx=8)):
        for side in (1, -1):
            for i in range(6):
                t = math.radians(-60 + 26 * i)
                blade(a, "Gold", .085 * hi[2], .036 * hi[2], .012 * hi[2], at(side * r * math.cos(t), r * math.sin(t), 0) @ at(rz=side * (90 + math.degrees(t)) if side > 0 else 90 - math.degrees(t), ry=38, rx=-34))
        gem(a, glow, .024 * hi[2], at(0, -r, .01 * hi[2]), 1.4, 5)


def shieldwall(a, s, glow):
    lo, hi, *_ = s
    h = hi[2]
    for side in (1, -1):
        with a.move(at(side * (hi[0] - .02 * h), (lo[1] + hi[1]) / 2 - .06 * h, .42 * h, ry=side * 90)):
            a.cyl("Gold", .16 * h, .03 * h, None, 14, r2=.13 * h, angle=1)
            a.cyl("#2A4A8E", .11 * h, .045 * h, None, 12, angle=1)
            gem(a, glow, .04 * h, at(z=.05 * h), .7, 6)


def feathers(a, s, glow):
    h = s[1][2]
    with a.move(at(0, (s[0][1] + s[1][1]) / 2 + .05 * h, .62 * h)):
        for side in (1, -1):
            for i in range(6):
                blade(a, ("White", "Gold", glow)[i % 3 if i % 3 != 2 or i == 5 else 0], (.62 - .05 * i) * h, .11 * h, .02 * h, at(side * .1 * h, .012 * h * i, 0, ry=side * (28 + 17 * i)))


def balloons(a, s, glow):
    h = s[1][2]
    for i, y, z, k in ridge(s, 3):
        x = (i - 1) * .16 * h
        a.tube("White", [(0, y, z - .02 * h), (x * .7, y, z + .14 * h), (x, y, z + .24 * h)], .006 * h, 4, 1)
        a.ball(("#FF5A52", "*FFD23E", "#4FA0FF")[i % 3], .068 * h, at(x, y, z + .3 * h, s=(1, 1, 1.25)), 2, angle=1)


def ruff(a, s, glow):
    lo, hi, head, back = s
    h = hi[2]
    y = lo[1] + (hi[1] - lo[1]) * .4
    with a.move(at(0, y, (back(y) or .7 * h) - .02 * h, rx=24)):
        for i, m in a.ring(12, .05 * h):
            with m:
                a.hull(("#FF5A52", "#A45CE8", "White")[i % 3], [(0, .06 * h, .01 * h), (0, -.06 * h, .01 * h), (.17 * h, 0, -.03 * h), (.02 * h, 0, .05 * h)])
                a.ball(glow, .02 * h, at(.175 * h, 0, -.03 * h), 1)


def ribbons(a, s, glow):
    lo, hi, *_ = s
    r = .5 * max(hi[0] - lo[0], hi[1] - lo[1])
    for k, c in enumerate(("*5CFFB0", "*E07CFF")):
        pts = []
        for i in range(15):
            t = math.radians(24 * i + 180 * k)
            pts.append((r * .98 * math.cos(t), (lo[1] + hi[1]) / 2 + r * .9 * math.sin(t), hi[2] * (.3 + .036 * i) + .05 * hi[2] * math.sin(3 * t)))
        a.tube(c, pts, [.012 * hi[2] + .016 * hi[2] * math.sin(math.pi * i / 14) for i in range(15)], 5, 1)


def rays(a, s, glow):
    _, hi, head, _ = s
    h = hi[2]
    with a.move(at(0, head.y + .06 * h, head.z - .06 * h)):
        a.torus("Gold", .16 * h, .014 * h, at(rx=90), 22, 4, angle=1)
        for i in range(9):
            t = -100 + 25 * i
            blade(a, glow if i % 2 else "Gold", (.13 + .06 * (i % 2 == 0)) * h, .04 * h, .014 * h, at(ry=t) @ at(z=.17 * h))


# world: (id, creature it grew from, height in studs, swapped colours, extra parts), from Common to Legendary; the sixth is in titans.py
CREATURES = {
    "Toxic": (("AcidBeetle", "MoonBeetle", 5.6, 0, [spikes]), ("VenomCobra", "GoldCobra", 6, 1, [crystals]), ("SludgeGolem", "LavaGolem", 6.8, 0, [halo]),
              ("PlagueReaper", "EclipseReaper", 7.6, 1, [shards]), ("MutantHydra", "CrystalHydra", 8.4, 0, [spikes, orbit])),
    "Candy": (("CaramelRhino", "CrystalRhino", 6, 0, [crown]), ("GingerGolem", "StoneGolem", 6, 1, [halo]), ("SugarFang", "MoonFang", 6.4, 0, [crystals]),
              ("CreamGriffin", "SkyGriffin", 8, 0, [crown]), ("JellyDragon", "FrostDragon", 9.4, 1, [orbit])),
    "Coral": (("ReefMantis", "CrystalMantis", 6, 0, [spikes]), ("TideKnight", "LunarKnight", 6.6, 1, [halo]), ("PearlHorn", "Stormhorn", 6.8, 0, [crystals]),
              ("AbyssDjinn", "Ifrit", 8.2, 0, [orbit]), ("SeaSerpent", "StarLeviathan", 9.2, 1, [spikes])),
    "Volcano": (("AshScorpion", "MagmaScorpion", 5.8, 1, [fire]), ("BasaltRhino", "CrystalRhino", 6.4, 1, [fire]), ("CinderMinotaur", "GoldMinotaur", 7.4, 0, [fire]),
                ("HellHound", "Cerberus", 7.4, 1, [spikes]), ("ObsidianDragon", "CrystalDragon", 9.6, 0, [fire])),
    "Jungle": (("VineBeast", "Thornback", 6, 0, [crystals]), ("JadeCobra", "GoldCobra", 6.2, 0, [crown]), ("MossGuardian", "Treant", 7, 1, [halo]),
               ("TempleLion", "SunLion", 7.2, 1, [crown]), ("EmeraldPhoenix", "SolarPhoenix", 9.2, 0, [orbit])),
    "Mecha": (("ScrapMech", "WarMech", 6.4, 0, [spikes]), ("SteelMantis", "CrystalMantis", 6.4, 1, [shards]), ("PistonGolem", "IceGolem", 6.8, 0, [orbit]),
              ("CyberMammoth", "WarMammoth", 7.8, 0, [crystals]), ("TurboDragon", "EmeraldDragon", 9.6, 1, [orbit])),
    "Storm": (("SparkFang", "IceFang", 6, 0, [crystals]), ("ThunderHorn", "Stormhorn", 6.8, 1, [halo]), ("CloudYeti", "YetiChief", 7.2, 0, [orbit]),
              ("TempestGriffin", "SkyGriffin", 8.4, 1, [shards]), ("LightningDragon", "GalaxyDragon", 9.8, 0, [halo])),
    "Shadow": (("BoneScorpion", "MagmaScorpion", 6, 0, [spikes]), ("CursedKnight", "AmethystKnight", 7.2, 0, [fire]), ("NightReaper", "EclipseReaper", 7.8, 0, [wings]),
               ("GraveHydra", "CrystalHydra", 8.4, 1, [spikes]), ("DreadColossus", "MoonColossus", 9, 0, [crown, orbit])),
    "Cloud": (("DawnBeetle", "MoonBeetle", 5.8, 1, [halo]), ("SkyGuard", "AnubisGuard", 7, 1, [wings]), ("HeavenLion", "SunLion", 7.2, 0, [wings]),
              ("MistSpirit", "PrismSpirit", 7.6, 0, [halo, orbit]), ("SunriseDragon", "FrostDragon", 9.8, 0, [halo])),
    "Ruby": (("GarnetRhino", "CrystalRhino", 6.4, 0, [crystals]), ("BloodMantis", "CrystalMantis", 6.6, 0, [spikes]), ("RubyKnight", "AmethystKnight", 7.6, 1, [crown]),
             ("ScarletReaper", "EclipseReaper", 8, 0, [halo]), ("CrimsonHydra", "CrystalHydra", 8.8, 0, [crystals, orbit])),
    "Neon": (("GlitchFang", "MoonFang", 6.6, 0, [spikes]), ("LaserMech", "WarMech", 7, 1, [halo]), ("PixelGolem", "StoneGolem", 7, 0, [orbit]),
             ("NeonCerberus", "Cerberus", 7.8, 1, [crystals]), ("CyberPhoenix", "SolarPhoenix", 9.6, 1, [orbit])),
    "Dragon": (("ScaleBeast", "Thornback", 6.4, 1, [spikes]), ("JadeRhino", "CrystalRhino", 6.8, 1, [wings]), ("FlameGuard", "AnubisGuard", 7.4, 0, [fire]),
               ("WyrmLeviathan", "StarLeviathan", 9, 0, [spikes]), ("BronzeDragon", "EmeraldDragon", 10, 0, [crown])),
    "Time": (("GearMantis", "CrystalMantis", 6.6, 1, [orbit]), ("HourGolem", "IceGolem", 7.2, 1, [halo]), ("ClockMinotaur", "GoldMinotaur", 7.8, 0, [orbit]),
             ("EraMammoth", "WarMammoth", 8.2, 1, [crown]), ("EternalPhoenix", "SolarPhoenix", 9.8, 0, [halo, orbit])),
    "Void": (("NullFang", "IceFang", 6.8, 1, [shards]), ("VoidKnight", "LunarKnight", 7.4, 0, [wings]), ("StarlessGolem", "LavaGolem", 7.8, 1, [crystals, orbit]),
             ("DarkIfrit", "Ifrit", 9, 0, [halo, shards]), ("NebulaDragon", "GalaxyDragon", 10, 1, [crown, orbit])),
    "Sakura": (("PetalMantis", "CrystalMantis", 6.6, 1, [petals]), ("BlossomTreant", "Treant", 7.4, 0, [petals]), ("RoninKnight", "NeonSamurai", 7.8, 1, [petals]),
               ("KoiSerpent", "FeatherSerpent", 8.6, 0, [halo]), ("PetalDragon", "EmeraldDragon", 10, 0, [petals, orbit])),
    "Pirate": (("BarnacleBeast", "Thornback", 6.8, 0, [crystals]), ("CannonGolem", "StoneGolem", 7.4, 1, [cannons]), ("ReefKraken", "Kraken", 7.8, 1, [crown]),
               ("TidalHydra", "CrystalHydra", 8.8, 0, [spikes]), ("StormWyvern", "GalaxyDragon", 10, 0, [cannons, orbit])),
    "Spore": (("CapBeetle", "MoonBeetle", 6.4, 1, [caps]), ("MyceliumGolem", "IceGolem", 7.4, 0, [caps]), ("SporeReaper", "EclipseReaper", 8, 0, [caps]),
              ("FungalHydra", "CrystalHydra", 8.8, 1, [caps]), ("GlowcapDragon", "FrostDragon", 10, 0, [caps, orbit])),
    "Toy": (("WindupRhino", "CrystalRhino", 6.8, 1, [key]), ("ToyBear", "GummyGiant", 7.4, 0, [key]), ("PlushYeti", "YetiChief", 7.8, 1, [key]),
            ("RoboLion", "SunLion", 7.8, 0, [key, halo]), ("PuppetDragon", "CrystalDragon", 10, 1, [key, crown])),
    "Phantom": (("GhostFang", "MoonFang", 7, 0, [wisps]), ("SpectreKnight", "LunarKnight", 7.6, 0, [wisps]), ("SoulColossus", "MoonColossus", 8.2, 1, [chains]),
                ("WraithCerberus", "Cerberus", 8.2, 0, [wisps]), ("PhantomLeviathan", "StarLeviathan", 9.6, 1, [wisps, chains])),
    "Olympus": (("MarbleLion", "SunLion", 7, 0, [laurel]), ("HopliteGuard", "AnubisGuard", 7.6, 0, [shieldwall]), ("Pegahorn", "Stormhorn", 7.8, 1, [feathers]),
                ("TitanMinotaur", "GoldMinotaur", 8.6, 0, [laurel]), ("SunGriffin", "SkyGriffin", 9.6, 0, [laurel, orbit])),
    "Circus": (("RingScorpion", "MagmaScorpion", 6.8, 1, [balloons]), ("StiltGolem", "LavaGolem", 7.8, 0, [ruff]), ("CannonMammoth", "WarMammoth", 8.2, 1, [ruff, cannons]),
               ("TricksterSpirit", "PrismSpirit", 8.4, 0, [balloons]), ("CarnivalPhoenix", "SolarPhoenix", 10, 1, [ruff, balloons])),
    "Aurora": (("PolarFang", "IceFang", 7, 0, [ribbons]), ("GlacierRhino", "CrystalRhino", 7.2, 0, [crystals, ribbons]), ("BorealYeti", "YetiChief", 8, 0, [crystals]),
               ("LumenGriffin", "SkyGriffin", 9, 1, [ribbons]), ("BorealDragon", "FrostDragon", 10.2, 0, [ribbons, halo])),
    "Quasar": (("PulsarMantis", "CrystalMantis", 7.2, 0, [orbit]), ("FlareMech", "TitanMech", 8, 1, [orbit]), ("NovaGolem", "LavaGolem", 8, 0, [fire, orbit]),
               ("PlasmaIfrit", "Ifrit", 9.2, 1, [shards, orbit]), ("SupernovaDragon", "GalaxyDragon", 10.4, 0, [fire, orbit])),
    "Origin": (("DawnLion", "SunLion", 7.4, 1, [rays]), ("StarSphinx", "RubySphinx", 8, 0, [rays]), ("LightKnight", "AmethystKnight", 8.2, 0, [feathers, rays]),
               ("AstralSerpent", "FeatherSerpent", 9.2, 1, [rays, orbit]), ("CreationDragon", "DragonEmperor", 10.6, 0, [rays, orbit])),
}


def creature(world, name, base, height, flip, extras):
    raw = RAW[base][0]

    def draw(a):
        a.tint = tint(world, flip)
        raw(a)
        probe = Asset(name)
        raw(probe)
        for extra in extras:
            extra(a, surface(probe), ("NeonOrange", "NeonCyan")[flip])
        a.tint = None
    # the size of the creature without its extra parts would jump: fit() measures all of it
    fit(name, height, draw)


for world, rows in CREATURES.items():
    for row in rows:
        creature(world, *row)

# ---------------------------------------------------------------- eggs: five for every world, painted anew
SHELLS = {
    "Toxic": ("Mars2", "Crystal2", "Moon2", "Mars4", "Crystal4"), "Candy": ("Golden1", "Ice3", "Earth3", "Earth4", "Golden5"), "Coral": ("Earth2", "Moon1", "Ice4", "Crystal2", "Earth5"),
    "Volcano": ("Mars1", "Mars3", "Crystal3", "Mars5", "Mars4"), "Jungle": ("Earth1", "Golden3", "Crystal2", "Earth3", "Golden4"), "Mecha": ("Moon4", "Golden2", "Mars3", "Crystal4", "Moon5"),
    "Storm": ("Earth2", "Moon3", "Ice4", "Ice5", "Golden4"), "Shadow": ("Moon1", "Mars2", "Moon5", "Crystal3", "Golden5"), "Cloud": ("Earth2", "Ice2", "Golden1", "Ice5", "Golden4"),
    "Ruby": ("Crystal1", "Mars1", "Golden2", "Crystal3", "Crystal5"), "Neon": ("Crystal4", "Earth4", "Moon4", "Crystal1", "Ice5"), "Dragon": ("Mars1", "Mars3", "Golden3", "Mars5", "Golden5"),
    "Time": ("Golden2", "Moon3", "Golden3", "Moon5", "Golden4"), "Void": ("Moon3", "Crystal1", "Mars4", "Crystal5", "Moon5"),
    "Sakura": ("Earth3", "Ice2", "Golden1", "Ice5", "Crystal5"), "Pirate": ("Mars1", "Golden2", "Earth2", "Moon4", "Golden5"), "Spore": ("Crystal2", "Moon1", "Earth3", "Mars2", "Crystal4"),
    "Toy": ("Earth4", "Ice1", "Ice3", "Golden2", "Moon4"), "Phantom": ("Moon3", "Earth2", "Ice4", "Moon5", "Mars2"), "Olympus": ("Golden3", "Earth2", "Golden4", "Crystal5", "Golden5"),
    "Circus": ("Earth4", "Ice3", "Golden1", "Mars5", "Earth5"), "Aurora": ("Ice2", "Ice4", "Crystal1", "Ice5", "Crystal5"), "Quasar": ("Mars4", "Moon5", "Crystal4", "Mars5", "Earth5"),
    "Origin": ("Golden4", "Crystal1", "Moon5", "Earth5", "Golden5"),
}


def shell(world, level, base):
    raw = EGGS["Egg" + base][0]

    def draw(a):
        a.tint = tint(world, level % 2)
        raw(a)
        if level == 3:  # wrapped in a ring of light
            a.torus("NeonCyan", 1.42, .06, at(z=1.45, rx=14, ry=9), 24, 4, angle=1)
        elif level == 4:
            for i, m in a.ring(6, 1.05, 10):
                with m:
                    a.crystal("NeonOrange" if i % 2 else "White", .17, .95 - .2 * (i % 2), at(z=-.02, ry=24), 5)
        elif level == 5:
            for k in (0, 1):
                a.torus(("NeonCyan", "NeonOrange")[k], 1.5 + .16 * k, .06, at(z=1.45, rx=22 - 50 * k, ry=16), 26, 4, angle=1)
        a.tint = None
    EGGS[f"Egg{world}{level}"] = (draw, ())


for world, bases in SHELLS.items():
    for i, base in enumerate(bases):
        shell(world, i + 1, base)

# ---------------------------------------------------------------- planets and grounds
# planet it is painted from, kind of ring, ground
GLOBES = {
    "Toxic": ("PlanetMars", 1, mars), "Candy": ("PlanetEarth", 3, moon), "Coral": ("PlanetEarth", 0, crystal), "Volcano": ("PlanetMars", 2, mars), "Jungle": ("PlanetEarth", 1, ice),
    "Mecha": ("PlanetMoon", 3, moon), "Storm": ("PlanetGolden", 0, golden), "Shadow": ("PlanetMoon", 2, crystal), "Cloud": ("PlanetGolden", 0, golden), "Ruby": ("PlanetCrystal", 1, crystal),
    "Neon": ("PlanetCrystal", 3, moon), "Dragon": ("PlanetMars", 3, mars), "Time": ("PlanetGolden", 2, golden), "Void": ("PlanetCrystal", 2, ice),
    "Sakura": ("PlanetEarth", 1, ice), "Pirate": ("PlanetEarth", 2, mars), "Spore": ("PlanetMoon", 1, crystal), "Toy": ("PlanetGolden", 3, moon), "Phantom": ("PlanetIce", 1, crystal),
    "Olympus": ("PlanetGolden", 1, golden), "Circus": ("PlanetCrystal", 3, moon), "Aurora": ("PlanetIce", 3, ice), "Quasar": ("PlanetMars", 3, mars), "Origin": ("PlanetGolden", 3, golden),
}
LAND_OF = {moon: "Moon", mars: "Mars", crystal: "Crystal", ice: "Ice", golden: "Golden"}


def world_globe(world, base, ring):
    raw = LANDS[base][0]

    def draw(a):
        a.tint = tint(world)
        raw(a)
        if ring == 1:
            with a.move(rx=20, ry=-12):
                a.revolve("NeonCyan", [(13, -.16), (13.8, -.16), (13.8, .16), (13, .16)], 36, None, 1)
                a.revolve("Orange", [(14.4, -.12), (16.4, -.12), (16.4, .12), (14.4, .12)], 36, None, 1)
        elif ring == 2:
            rnd = random.Random(len(world))
            with a.move(rx=-16, ry=14):
                for i in range(26):
                    a.rock(("Dark", "Grey", "Red")[i % 3], rnd.uniform(.5, 1.15), rot(z=i * 360 / 26) @ at(rnd.uniform(13.6, 16.4), 0, rnd.uniform(-.5, .5)), i, 1, .2)
        elif ring == 3:
            for k in range(2):
                a.torus(("NeonCyan", "NeonOrange")[k], 13.2 + 1.8 * k, .26, at(rx=24 - 56 * k, ry=18), 40, 5, angle=1)
        a.tint = None
    LANDS["Planet" + world] = (draw, ())


def world_ground(world, fn):
    def draw(a, kind):
        a.tint = tint(world, land=True)
        fn(a, kind)
        a.tint = None
    LANDS[world + "Ground"] = (lambda a: draw(a, 0), "collide")
    LANDS[world + "Ground2"] = (lambda a: draw(a, 1), "collide")


for world, (base, ring, fn) in GLOBES.items():
    world_globe(world, base, ring)
    world_ground(world, fn)

# ---------------------------------------------------------------- plants, rocks and buildings, painted anew: <World><Prop>
SCENERY = {
    "Toxic": "MushroomGiant MarsSpire GlowBulb SpiralPlant RockArch", "Candy": "MushroomPink SnowPine CrystalCluster MoonRock Tree", "Coral": "SpiralPlant GlowBulb RockArch VioletShroom MoonRock",
    "Volcano": "MarsSpire MarsCrystal RockArch Mesa RockBig", "Jungle": "Tree MushroomFlat Obelisk SpiralPlant RockArch", "Mecha": "MoonDome MarsDrill GoldPillar SolarPanel Obelisk",
    "Storm": "GoldPillar CrystalGiant FloatingIsland Obelisk CrystalCluster", "Shadow": "Obelisk VioletShroom Tree MarsSpire GoldGate", "Cloud": "GoldTree GoldPillar GoldGate FloatingIsland Astrolabe",
    "Ruby": "CrystalGiant CrystalCluster CrystalArch MarsSpire MoonRock", "Neon": "CrystalGiant GoldPillar CrystalArch GlowBulb Obelisk", "Dragon": "MarsSpire RockArch Mesa GoldPillar MarsCrystal",
    "Time": "Astrolabe GoldPillar GoldGate Obelisk GoldTree", "Void": "CrystalGiant CrystalArch MarsSpire Obelisk CrystalCluster",
    "Sakura": "Tree MushroomFlat GoldGate RockArch MoonRock", "Pirate": "MushroomFlat RockArch RockBig MarsSpire GoldPillar", "Spore": "MushroomGiant MushroomPink VioletShroom GlowBulb SpiralPlant",
    "Toy": "MoonDome GoldPillar SnowPine MushroomPink Obelisk", "Phantom": "Tree Obelisk GoldGate MarsSpire VioletShroom", "Olympus": "GoldPillar GoldGate GoldTree Obelisk Astrolabe",
    "Circus": "MushroomPink MoonDome GlowBulb GoldPillar CrystalArch", "Aurora": "SnowPine CrystalCluster CrystalGiant CrystalArch MoonRock", "Quasar": "MarsCrystal MarsSpire CrystalGiant Astrolabe MarsDrill",
    "Origin": "GoldTree Astrolabe CrystalGiant GoldPillar FloatingIsland",
}


def world_prop(world, base):
    raw, solid_ = PROPS[base]

    def draw(a):
        a.tint = tint(world, base in ("Tree", "MushroomPink", "SnowPine", "GoldTree"))
        raw(a)
        a.tint = None
    PROPS[world + base] = (draw, solid_)


for world, names in SCENERY.items():
    for base in names.split():
        world_prop(world, base)
