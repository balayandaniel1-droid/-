"""python scene.py map.json out.png|out_dir w h scene.json ...
Draws scenes written by tests/film.luau as the camera of the game sees them.
map.json: RE_DUMP=map.json lune run map/build. Particles are painted over the picture as soft spots.
RE_FONTS: folder with montserrat-cyrillic-wght-normal.woff2 and montserrat-latin-wght-normal.woff2 for the letters in the air."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: must come before mathutils
import numpy as np
from mathutils import Matrix, Vector
import render as R
import map_preview as Map

CENTERS = {k: Vector((v, 0, 0)) for k, v in Map.CENTER.items()} | {"Galaxy": Vector((0, 0, 6000))}


def paint(path, particles, camera, fov, hidden):
    """Puts the particles into the picture, far ones first."""
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    back = camera.inverted()
    scale = h / 2 / math.tan(math.radians(fov) / 2)
    order = []
    for p in particles:
        at = back @ Vector(p["at"])
        if at.z < -.5 and p["alpha"] > .01 and p["size"] > .02:
            order.append((at.z, at, p))
    order.sort(key=lambda e: e[0])
    for z, at, p in order:
        r = p["size"] / 2 * scale / -z
        cx, cy = w / 2 + at.x * scale / -z, h / 2 + at.y * scale / -z
        if r < .4 or cx + r < 0 or cy + r < 0 or cx - r > w or cy - r > h:
            continue
        seen = hidden(Vector(p["at"]))
        if not seen:
            continue
        x0, x1, y0, y1 = max(0, int(cx - r)), min(w, int(cx + r) + 2), max(0, int(cy - r)), min(h, int(cy + r) + 2)
        yy, xx = np.mgrid[y0:y1, x0:x1]
        dx, dy = (xx - cx) / r, (yy - cy) / r
        d = np.sqrt(dx * dx + dy * dy)
        if p["image"].startswith("sparkles"):
            a = np.clip(1 - d, 0, 1) ** 3 + np.clip(1 - np.abs(dx) * 9 - np.abs(dy), 0, 1) + np.clip(1 - np.abs(dy) * 9 - np.abs(dx), 0, 1)
            a = np.clip(a, 0, 1)
        elif p["image"].startswith("smoke"):
            a = np.clip(1.15 - d, 0, 1) ** 1.3 * .8
        else:
            a = np.clip(1 - d, 0, 1) ** 1.1
        a = (a * p["alpha"])[..., None]
        c = np.array(p["color"], np.float32)
        spot = px[y0:y1, x0:x1, :3]
        glow = p["glow"]
        spot[...] = spot * (1 - a * (1 - glow)) + c * a
    np.clip(px, 0, 1, out=px)
    img.pixels.foreach_set(px.ravel())
    img.save()


FONTS = {}


def font(size):
    """Heavy letters: one file has the Cyrillic ones, the other one digits and Latin."""
    from PIL import ImageFont
    if size not in FONTS:
        pair = []
        for name in ("cyrillic", "latin"):
            face = ImageFont.truetype(os.path.join(os.environ["RE_FONTS"], f"montserrat-{name}-wght-normal.woff2"), size)
            face.set_variation_by_axes([850])
            pair.append(face)
        FONTS[size] = pair
    return FONTS[size]


def letters(path, signs, camera, fov):
    """Signs of the game (BillboardGui sized in studs), far ones first; nothing hides them here."""
    if not signs or "RE_FONTS" not in os.environ:
        return
    from PIL import Image, ImageDraw
    img = Image.open(path).convert("RGB")
    draw, (w, h) = ImageDraw.Draw(img), img.size
    back, scale = camera.inverted(), h / 2 / math.tan(math.radians(fov) / 2)
    seen = [(back @ Vector(s["at"]), s) for s in signs]
    for at, sign in sorted(((a, s) for a, s in seen if a.z < -1), key=lambda e: e[0].z):
        stud = scale / -at.z
        cx, top = w / 2 + at.x * stud, h / 2 - at.y * stud - sign["h"] * stud / 2
        for line in sign["lines"]:
            high, wide = line["h"] * sign["h"] * stud, sign["w"] * stud
            size = max(1, int(high / 1.22))
            split = lambda f: [(c, f[0] if "\u0400" <= c <= "\u04ff" else f[1]) for c in line["text"]]
            length = sum(f.getlength(c) for c, f in split(font(size)))
            if length > wide:
                size = max(1, int(size * wide / length))
                length = sum(f.getlength(c) for c, f in split(font(size)))
            if size < 4:
                continue
            x, y = cx - length / 2, top + line["y"] * sign["h"] * stud + high / 2
            for border in (True, False):
                at_x = x
                for c, f in split(font(size)):
                    edge = max(1, round(line["stroke"] * h / 430)) if border else 0
                    draw.text((at_x, y), c, font=f, fill="#1B1B24" if border else "#" + line["color"], anchor="lm", stroke_width=edge, stroke_fill="#1B1B24")
                    at_x += f.getlength(c)
    img.save(path)


def air(data, world):
    """Sky and haze of a scene; the haze is a part of the materials."""
    dense = data.get("density", 0)
    if world:
        top, horizon, haze, ambient, sun, power = Map.SKY[world]
        if dense > .4:  # inside a cloud
            return (data["air"], data["air"], 520 * (1 - dense) + 40, 60, 1, ambient, sun, power)
        return (top, horizon, haze, 250, .9, ambient, sun, power)
    if dense > .05:
        return (data["air"], data["air"], 520 * (1 - dense) + 40, 60, min(1, dense * 2), 1, "FFF6E8", 3.2)
    return ("7C82C8", "7C82C8", 0, 0, 0, .8, "FFF6E8", 3.4)


class Stage:
    """Keeps the map between the pictures of one world."""
    def __init__(self, dump, w, h):
        self.dump, self.w, self.h, self.key, self.extra, self.cache = dump, w, h, None, [], {}

    def prepare(self, data):
        world = data.get("world")
        sky = air(data, world)
        hidden = [(p[0], p[2]) for p in data.get("hidden", [])] if world else []
        key = (world, sky, str(hidden))
        if key == self.key:
            return
        self.key, self.extra, self.cache = key, [], {}
        R.reset()
        R.setup(self.w, self.h, 8, sun_dir=(46, 0, 150), sun=sky[7], sun_color=sky[6])
        R.sky(sky[0], sky[1], sky[2], near=sky[3], most=sky[4], strength=sky[5])
        if world:
            order = sorted(self.dump["marks"].items(), key=lambda kv: kv[1])
            i = [k for k, _ in order].index(world)
            hi = order[i + 1][1] - 1 if i + 1 < len(order) else len(self.dump["items"])
            items = [it for it in self.dump["items"][order[i][1] - 1:hi] if not it.get("example")]
            items = [it for it in items if it.get("model", "")[:8] != "Terminal" or all(math.dist((it["cf"][0], it["cf"][2]), p) > 1 for p in hidden)]
            Map.build(items, Matrix.Translation(-CENTERS[world]), cache=self.cache)

    def draw(self, data, out):
        self.prepare(data)
        for ob in self.extra:
            bpy.data.objects.remove(ob)
        camera, world = Map.cf(data["camera"]), data.get("world")
        # the open space is far away from everything, so its middle is the camera
        middle = CENTERS[world] if world else camera.translation.copy()
        shift = Matrix.Translation(-middle)
        self.extra = Map.build(data["items"], shift, cache=self.cache)
        if not bpy.context.scene.camera:
            R.camera(Vector((0, 0, 0)), Vector((0, 1, 0)), 60)
        cam = bpy.context.scene.camera
        cam.matrix_world = Map.MI @ (shift @ camera)
        cam.data.sensor_fit, cam.data.angle_y, cam.data.clip_end = "VERTICAL", math.radians(data["fov"]), 20000
        R.shoot(out)
        depsgraph, eye = bpy.context.evaluated_depsgraph_get(), Map.MI @ (camera.translation - middle)

        def visible(point):
            to = Map.MI @ (point - middle) - eye
            return not bpy.context.scene.ray_cast(depsgraph, eye, to.normalized(), distance=to.length)[0]

        paint(out, data.get("particles", []), camera, data["fov"], visible)
        letters(out, data.get("signs", []), camera, data["fov"])


def main():
    dump_path, out, w, h, *scenes = sys.argv[1:]
    stage = Stage(json.load(open(dump_path)), int(w), int(h))
    for path in scenes:
        target = out if out.endswith(".png") else os.path.join(out, os.path.basename(path)[:-5] + ".png")
        stage.draw(json.load(open(path)), target)


main()
