"""The pictures of the game page, made of the models of the game.
python blender/cover.py icon|cover out.png width height [samples]
RE_FONTS: folder with montserrat-latin-wght-normal.woff2 for the title of the cover."""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh  # noqa: must come before mathutils
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, zoom
import render as R
from assets import PACKS
from kit import Asset

EVERY = {k: v for pack in PACKS.values() for k, v in pack.items()}
rng = random.Random(4)


def turn(x=0, y=0, z=0):
    """Degrees; first round the own axis (z), then forward (x), then to the side (y)."""
    return Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X") @ Matrix.Rotation(math.radians(z), 4, "Z")


def put(name, at, high, rotation=Matrix()):
    """A model so high, its middle at this place. Returns the matrix from the model to the scene and its bounds."""
    a = Asset(name)
    EVERY[name][0](a)
    meshes = a.finish()
    points = [v.co for m in meshes.values() for v in m.vertices]
    lo, hi = (Vector([f(p[k] for p in points) for k in range(3)]) for f in (min, max))
    scale = high / (hi.z - lo.z)
    place = Matrix.Translation(at) @ rotation @ Matrix.Scale(scale, 4) @ Matrix.Translation(-(lo + hi) / 2)
    for m in meshes.values():
        m.transform(place)
    R.spawn(meshes)
    return place, lo, hi


def polish(edge=.05):
    """Round edges that catch the light, a little gloss: plastic like a toy."""
    for m in bpy.data.materials:
        b = m.node_tree and m.node_tree.nodes.get("Principled BSDF")
        if not b or m.get("plain"):
            continue
        bevel = m.node_tree.nodes.new("ShaderNodeBevel")
        bevel.samples = 4
        bevel.inputs["Radius"].default_value = edge
        m.node_tree.links.new(bevel.outputs[0], b.inputs["Normal"])
        b.inputs["Roughness"].default_value = .38
        b.inputs["Specular IOR Level"].default_value = .5
        b.inputs["Coat Weight"].default_value = .25
        b.inputs["Coat Roughness"].default_value = .2


def lamp(at, aim, color, power, size):
    light = bpy.data.lights.new("lamp", "AREA")
    light.energy, light.color, light.size = power, R.srgb(color), size
    o = bpy.data.objects.new("lamp", light)
    o.location = at
    o.rotation_euler = (Vector(aim) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)


def bulb(at, color, power, size=1.0):
    light = bpy.data.lights.new("bulb", "POINT")
    light.energy, light.color, light.shadow_soft_size = power, R.srgb(color), size
    o = bpy.data.objects.new("bulb", light)
    o.location = at
    bpy.context.scene.collection.objects.link(o)


def flame():
    """White in the heart, yellow, orange and red at the rim and at the tip; the tip fades away."""
    m = bpy.data.materials.get("flame")
    if m:
        return m
    m = bpy.data.materials.new("flame")
    m["plain"] = 1
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    out, e, clear, mix, rim, far, ramp, total, fade = (t.nodes.new("ShaderNode" + k) for k in (
        "OutputMaterial", "Emission", "BsdfTransparent", "MixShader", "LayerWeight", "Attribute", "ValToRGB", "Math", "MapRange"))
    rim.inputs[0].default_value = .5
    far.attribute_name = "far"
    total.operation, total.inputs[2].default_value = "MULTIPLY_ADD", 0
    half = t.nodes.new("ShaderNodeMath")
    half.operation, half.inputs[1].default_value = "MULTIPLY", .62
    t.links.new(far.outputs["Fac"], half.inputs[0])
    t.links.new(rim.outputs["Facing"], total.inputs[0])
    total.inputs[1].default_value = .62
    t.links.new(half.outputs[0], total.inputs[2])
    t.links.new(total.outputs[0], ramp.inputs[0])
    stops = ramp.color_ramp.elements
    stops[0].position, stops[0].color = .12, (1, 1, .92, 1)
    stops[1].position, stops[1].color = .9, (*R.srgb("FF3A12"), 1)
    for at, color in ((.3, "FFE45A"), (.58, "FF9416")):
        stops.new(at).color = (*R.srgb(color), 1)
    t.links.new(ramp.outputs[0], e.inputs[0])
    e.inputs[1].default_value = 1.35
    fade.inputs[1].default_value, fade.inputs[2].default_value = .72, 1
    t.links.new(far.outputs["Fac"], fade.inputs[0])
    t.links.new(fade.outputs[0], mix.inputs[0])
    t.links.new(e.outputs[0], mix.inputs[1])
    t.links.new(clear.outputs[0], mix.inputs[2])
    t.links.new(mix.outputs[0], out.inputs[0])
    return m


def body(mesh, material, matrix=Matrix()):
    mesh.transform(matrix)
    for p in mesh.polygons:
        p.use_smooth = True
    mesh.materials.append(material)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("body", mesh))


def fire(nozzle, way, wide, long):
    """A flame with five tongues along the way of the exhaust."""
    to = Matrix.Translation(nozzle) @ way.to_track_quat("Z", "Y").to_matrix().to_4x4()
    bm = bmesh.new()
    rings, sides, tongues = 40, 60, 5
    loops, far = [], []
    for i in range(rings + 1):
        k = i / rings
        loop = []
        for j in range(sides):
            a = j * math.tau / sides
            tip = 1 - .3 * (.5 - .5 * math.cos(a * tongues))
            q = min(k / tip, 1)
            r = wide * (.62 + .5 * math.sin(min(q * 3, 1) * math.pi / 2)) * (1 - q ** 1.5) * (1 + .1 * math.cos(a * tongues) * q) + .001
            loop.append(bm.verts.new((r * math.cos(a), r * math.sin(a), min(k, tip) * long)))
            far.append(q)
        loops.append(loop)
    for a, b in zip(loops, loops[1:]):
        for j in range(sides):
            bm.faces.new((a[j], a[(j + 1) % sides], b[(j + 1) % sides], b[j]))
    me = bpy.data.meshes.new("fire")
    bm.to_mesh(me)
    me.attributes.new("far", "FLOAT", "POINT").data.foreach_set("value", far)
    body(me, flame(), to)


def cloud(at, size, color, light=0.0, warm="FF8A30"):
    key = f"cloud{color}{light}"
    m = bpy.data.materials.get(key)
    if not m:
        m = bpy.data.materials.new(key)
        m["plain"] = 1
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*R.srgb(color), 1)
        b.inputs["Roughness"].default_value = 1
        b.inputs["Specular IOR Level"].default_value = 0
        b.inputs["Emission Color"].default_value = (*R.srgb(warm), 1)
        b.inputs["Emission Strength"].default_value = light
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=4, radius=size)
    me = bpy.data.meshes.new("cloud")
    bm.to_mesh(me)
    body(me, m, Matrix.Translation(at))


def trail(start, way, side, long, wide, count, grow=1.0):
    """Puffs of smoke that get larger and colder behind the rocket."""
    up = way.cross(side).normalized()
    for i in range(count):
        k = (i + rng.random()) / count
        far = wide * (.35 + k * 1.5 * grow)
        a = rng.random() * math.tau
        r = far * math.sqrt(rng.random())
        at = start + way * (k ** 1.15 * long) + side * math.cos(a) * r + up * math.sin(a) * r
        heat = max(0, 1 - k * 2.2)
        color = ("FFE2B8", "FFD0C8", "EBD9FF", "D9DCFF")[min(3, int(k * 4))]
        cloud(at, wide * (.34 + k * .75) * (.7 + rng.random() * .6), color, round(heat * 4) / 4 * 1.5)


def shoot(w, h, samples, eye, aim, fov, out):
    s = bpy.context.scene
    R.camera(eye, aim, fov)
    s.cycles.samples, s.cycles.max_bounces, s.cycles.transparent_max_bounces = samples, 5, 24
    s.render.film_transparent = True
    s.render.image_settings.color_mode = "RGBA"
    R.shoot(out)
    return np.asarray(Image.open(out).convert("RGBA"), np.float32) / 255


def begin(ambient="6A5CD8", strength=.55):
    R.reset()
    R.setup(64, 64, 8, sky=(ambient, strength), sun=0, transparent=True)


def size(w, h):
    s = bpy.context.scene.render
    s.resolution_x, s.resolution_y = w, h


# ------------------------------------------------------------------ painting
def rgb(color):
    return np.array([int(color[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def noise(w, h, cells, seed):
    """Soft clouds between 0 and 1."""
    r, total = np.random.default_rng(seed), np.zeros((h, w), np.float32)
    for octave in range(5):
        c = cells * 2 ** octave
        small = r.random((max(2, round(c * h / w)) + 3, c + 3), np.float32)
        big = zoom(small, (h / (small.shape[0] - 3) , w / (small.shape[1] - 3)), order=3)
        total += big[:h, :w] / 2 ** octave
    total -= total.min()
    return total / total.max()


def space(w, h, middle, near, deep, haze, second, seed=3):
    """Night sky: light in the middle, coloured mist, rays, stars."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    dx, dy = (x - middle[0] * w) / h, (y - middle[1] * h) / h
    far = np.sqrt(dx * dx + dy * dy)
    k = np.clip(far / .95, 0, 1)[..., None] ** .8
    img = rgb(near) * (1 - k) + rgb(deep) * k
    mist = noise(w, h, 3, seed)[..., None]
    img += rgb(haze) * np.clip(mist - .42, 0, 1) * 1.1 * (.35 + .65 * (1 - k))
    img += rgb(second) * np.clip(noise(w, h, 4, seed + 1)[..., None] - .5, 0, 1) * .9
    angle = np.arctan2(dy, dx)
    rays = np.clip(np.sin(angle * 9 + 1) * .5 + np.sin(angle * 17 + 2) * .35 + np.sin(angle * 31) * .15, 0, 1)
    img += rgb("FFC8F0") * (rays * np.clip(1 - far / 1.05, 0, 1) ** 1.2 * .2)[..., None]
    r, stars = np.random.default_rng(seed), np.zeros((h, w), np.float32)
    for _ in range(int(w * h / 2600)):
        sx, sy = r.integers(2, w - 3), r.integers(2, h - 3)
        stars[sy, sx] = r.random() ** 3 * 3 + .3
    img += gaussian_filter(stars, h / 1100)[..., None] * 3 * (h / 1080) ** 2 * np.array([.95, .95, 1])
    return img


def twinkle(img, x, y, r, color, power=1.0):
    """A star with four points."""
    h, w = img.shape[:2]
    x0, x1, y0, y1 = max(0, int(x - r)), min(w, int(x + r) + 1), max(0, int(y - r)), min(h, int(y + r) + 1)
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1]
    dx, dy = np.abs(xx - x) / r, np.abs(yy - y) / r
    a = np.clip(1 - dx - dy * 14, 0, 1) + np.clip(1 - dy - dx * 14, 0, 1) + np.clip(1 - np.hypot(dx, dy) * 2.6, 0, 1) ** 2
    img[y0:y1, x0:x1] += rgb(color) * (np.clip(a, 0, 1.4) * power)[..., None]


def over(img, layer):
    """Straight alpha over the picture."""
    a = layer[..., 3:]
    return img * (1 - a) + layer[..., :3] * a


def halo(img, layer, color, radius, power):
    return img + rgb(color) * (gaussian_filter(layer[..., 3], radius) * (1 - layer[..., 3] * .0) * power)[..., None]


def bloom(img, radius, power, low=.82):
    bright = np.clip(img - low, 0, 1.5)
    wide = sum(np.stack([gaussian_filter(bright[..., c], radius * f) for c in range(3)], -1) * g for f, g in ((.35, .6), (1, .5), (2.6, .45)))
    return img + wide * power


def grade(img, colour=1.12, contrast=1.06):
    grey = img.mean(-1, keepdims=True)
    img = grey + (img - grey) * colour
    img = (img - .5) * contrast + .5
    h, w = img.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    edge = np.clip(np.hypot((x / w - .5) * 1.25, (y / h - .5) * 1.25) - .42, 0, 1)
    return np.clip(img * (1 - edge[..., None] * .75), 0, 1)


# ------------------------------------------------------------------ the scenes
def light_all(fire_at, key=1.0):
    lamp((-10, -28, 20), (0, 0, 0), "FFF4E6", 5600 * key, 9)     # key, from the front at the left
    lamp((16, -26, 6), (4, -6, -4), "FFE9C8", 2600 * key, 8)     # a softer one for the faces
    lamp((22, 10, 14), (0, 0, 0), "FF6AE0", 9000, 8)       # pink edge from behind
    lamp((-20, 14, 4), (0, 0, 0), "39C8FF", 4200, 8)       # blue edge from behind
    lamp((6, -24, -10), (0, 0, 0), "8E7BFF", 1500, 12)     # soft violet from below
    bulb(fire_at, "FF8A30", 2600, 1.5)


def rocket(name, at, high, rotation, wide, long, smoke):
    place, lo, hi = put(name, at, high, rotation)
    scale = place.to_scale().x
    way = (place.to_3x3() @ Vector((0, 0, -1))).normalized()
    nozzle = place @ Vector((0, 0, lo.z)) - way * .1
    fire(nozzle - way * .4, way, wide, long)
    side = way.cross(Vector((0, 1, 0))).normalized()
    trail(nozzle + way * long * .62, way, side, *smoke)
    return nozzle + way * 2.2, scale


def title(w, h, lines, at, high, lean=-5.0):
    """Heavy letters with a thick dark edge, a coloured gradient and a gloss, a little askew. Returns a layer (straight alpha)."""
    font = ImageFont.truetype(os.path.join(os.environ["RE_FONTS"], "montserrat-latin-wght-normal.woff2"), int(high))
    font.set_variation_by_axes([900])
    layer = Image.new("RGBA", (w, h))
    y = at[1]
    for text, top, low, factor in lines:
        size_px = int(high * factor)
        face = font.font_variant(size=size_px)
        face.set_variation_by_axes([900])
        box = face.getbbox(text)
        edge, pad = int(size_px * .1), int(size_px * .3)
        tw, th = box[2] - box[0] + pad * 2, box[3] - box[1] + pad * 2
        spot = (pad - box[0], pad - box[1])
        mask, outline, deep = (Image.new("L", (tw, th)) for _ in range(3))
        ImageDraw.Draw(mask).text(spot, text, 255, face)
        ImageDraw.Draw(outline).text(spot, text, 255, face, stroke_width=edge, stroke_fill=255)
        for i in range(int(size_px * .1)):  # thickness of the letters
            deep.paste(255, (0, i), outline)
        k = np.clip((np.arange(th) - pad) / (th - 2 * pad), 0, 1)[:, None, None]
        fill = np.broadcast_to(rgb(top) * (1 - k) + rgb(low) * k, (th, tw, 3)).copy()
        fill[(np.arange(th) - pad) / (th - 2 * pad) < .42] += .16
        inner = np.asarray(mask, np.float32) / 255
        rim = np.clip(inner - np.roll(inner, int(size_px * .025), 0), 0, 1)
        fill = np.clip(fill + rim[..., None] * .5, 0, 1)
        face_layer = Image.fromarray(np.dstack([fill * 255, inner * 255]).astype(np.uint8), "RGBA")
        word = Image.new("RGBA", (tw, th))
        word.paste("#120A33", (0, 0), deep)
        word.paste("#241363", (0, 0), outline)
        word.alpha_composite(face_layer)
        layer.alpha_composite(word, (int(at[0]), int(y)))
        y += (box[3] - box[1]) + size_px * .2
    return np.asarray(layer.rotate(-lean, Image.BICUBIC, center=(at[0], at[1])), np.float32) / 255


def drop(img, layer, radius, down, power):
    """The shadow of a layer on what is behind it."""
    a = np.roll(gaussian_filter(layer[..., 3], radius), int(down), 0)
    return img * (1 - np.clip(a * power, 0, 1)[..., None]) + rgb("0C0630") * np.clip(a * power, 0, 1)[..., None]


def save(img, out):
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(out)


def icon(w, h, samples, out):
    begin()
    size(w, h)
    put("PlanetCrystal", (-9.5, 26, 9.5), 9, turn(20, 0, 30))
    put("PlanetGolden", (13.5, 40, -1), 9, turn(18, -14, 0))
    lamp((-20, -10, 26), (0, 30, 0), "FFF0DC", 26000, 14)
    lamp((24, 40, 10), (0, 30, 0), "FF6AE0", 16000, 10)
    far = shoot(w, h, max(16, samples // 2), (0, -30, 0), (0, 0, 0), 36, out)

    begin()
    size(w, h)
    glowing, _ = rocket("StarterRocket", (-1, 0, 3.2), 14, turn(-24, 24, 24), 1.25, 7.2, (8, 2.3, 60))
    put("EmeraldDragon", (3.2, -7.5, -2.7), 10.2, turn(-8, 0, -46))
    light_all(glowing, .55)
    lamp((-4, -30, 2), (3, -7, -2), "FFF6E0", 2600, 5)     # the eyes and the teeth
    lamp((16, 2, 6), (4, -7, 0), "FFD08A", 5200, 4)        # a warm edge on the wings
    polish()
    near = shoot(w, h, samples, (0, -30, 0), (0, 0, 0), 36, out)

    img = space(w, h, (.5, .45), "A648EC", "1B0F52", "FF5AC0", "3A7BFF")
    img = over(halo(img, far, "B9A0FF", h * .02, .35), far)
    for _ in range(30):
        twinkle(img, rng.random() * w, rng.random() * h, h * (.008 + rng.random() ** 2 * .035), "FFF2D0", .9)
    img = over(halo(img, near, "FFB0F0", h * .035, .35), near)
    save(grade(bloom(img, h * .02, .42)), out)


def cover(w, h, samples, out):
    eye, aim = (0, -30, 0), (0, 0, 0)
    begin()
    size(w, h)
    put("PlanetEarth", (0, 60, -81), 140, turn(80, 0, 290))
    put("PlanetCrystal", (27, 44, 14.5), 8, turn(20, 0, 30))
    put("PlanetGolden", (46, 60, 8.5), 6, turn(18, -14, 0))
    put("PlanetCandy", (-2, 60, -2), 7, turn(12, 10, 0))
    lamp((-50, -20, 60), (0, 60, 0), "FFF0DC", 85000, 30)
    lamp((60, 60, 20), (0, 60, 0), "FF6AE0", 90000, 20)
    far = shoot(w, h, max(16, samples // 2), eye, aim, 36, out)

    begin()
    size(w, h)
    glowing, _ = rocket("StarterRocket", (7.2, 4, 4), 13.4, turn(-20, 36, 24), 1.2, 7.4, (16, 2.2, 110))
    light_all(glowing)
    lamp((2, -28, 12), (8, 4, 4), "FFF4E6", 6500, 7)
    polish()
    middle = shoot(w, h, samples, eye, aim, 36, out)

    begin()
    size(w, h)
    put("EmeraldDragon", (-9.2, -7, -3.3), 9.2, turn(-6, 0, 36))
    put("DragonEmperor", (9.6, -7, -3.5), 8.6, turn(-6, 0, -30))
    put("EggGolden5", (3.1, -10, -4.5), 4.2, turn(-8, 8, -12))
    put("Bolt", (-1.9, -11, -3.4), 4.2, turn(-6, -6, 10))
    light_all((2, 2, -6))
    lamp((0, -32, 4), (0, -7, -3), "FFF6E0", 4200, 8)
    lamp((12, -26, 4), (9.6, -7, -3), "FFE2C0", 4200, 5)    # the red one is dark by itself
    polish()
    near = shoot(w, h, samples, eye, aim, 36, out)

    img = space(w, h, (.62, .42), "A648EC", "170C4A", "FF5AC0", "3A7BFF", 5)
    img = over(halo(img, far, "7FB0FF", h * .025, .5), far)
    for _ in range(40):
        twinkle(img, rng.random() * w, rng.random() * h * .7, h * (.008 + rng.random() ** 2 * .035), "FFF2D0", .9)
    img = over(halo(img, middle, "FFB0F0", h * .035, .35), middle)
    name = title(w, h, (("ROCKET", "FFF36B", "FF9A1A", 1), ("ESCAPE", "9BF6FF", "2E8BFF", 1)), (w * .035, h * .07), h * .2)
    img = bloom(img, h * .02, .42)
    img = over(drop(img, name, h * .015, h * .012, .6), name)
    img = over(halo(img, near, "FFB0F0", h * .02, .25), near)
    save(grade(img), out)


if __name__ == "__main__":
    kind, path, wide_px, high_px = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
    {"icon": icon, "cover": cover}[kind](wide_px, high_px, int(sys.argv[5]) if len(sys.argv) > 5 else 160, path)
