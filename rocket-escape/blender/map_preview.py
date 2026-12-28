"""python map_preview.py map.json World out.png  camX camY camZ  tgtX tgtY tgtZ [fov] [w h]  [out.png ...more views]
Renders the map (RE_DUMP=map.json lune run map/build) with the geometry of assets/models.
Coordinates are Roblox ones, relative to the centre of the world."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Matrix, Vector
import render as R
import solid

# sky: top, horizon, haze distance, light of the sky, colour and power of the sun
SKY = {"Earth": ("3F8CFF", "CBE6FF", 2600, 1.0, "FFF3DC", 3.1), "Moon": ("7880B2", "7880B2", 0, .8, "FFF6E6", 3.4), "Mars": ("F0A070", "FFCFA0", 1500, .85, "FFD9B0", 3.0),
       "Crystal": ("2A1366", "7A48D8", 1300, 1.25, "E0C8FF", 1.9), "Ice": ("6FB6F2", "E2F4FF", 1500, .9, "F6FCFF", 2.5), "Golden": ("6FB4F0", "FFE9B8", 2200, .85, "FFE6B0", 3.0),
       "Galaxy": ("12062E", "5A2A9C", 0, 1.6, "E0C8FF", 1.8)}
CENTER = {"Earth": 0, "Moon": 4000, "Mars": 8000, "Crystal": 12000, "Ice": 16000, "Golden": 20000}
FAR = "Toxic Candy Coral Volcano Jungle Mecha Storm Shadow Cloud Ruby Neon Dragon Time Void Sakura Pirate Spore Toy Phantom Olympus Circus Aurora Quasar Origin".split()

def world_sky(world):
    """Sky and place of a far world from src/shared/Config/Worlds.luau."""
    import re
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    text = open(os.path.join(root, "src/shared/Config/Worlds.luau"), encoding="utf-8").read()
    text = text[text.index(f'id = "{world}"'):]
    get = lambda key: re.search(rf"\b{key} = (?:c\(\"(\w+)\"\)|([\d.]+))", text)
    colour, number = lambda key: get(key).group(1), lambda key: float(get(key).group(2))
    x, z = re.search(r"Vector3.new\((-?\d+), 0, (-?\d+)\)", text).groups()
    return (colour("decay"), colour("color"), 1700, .9, colour("sun"), number("brightness") * 1.1), (float(x), float(z))

M = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
MI = M.inverted()


def cf(c):
    x, y, z, a, b, cc, d, e, f, g, h, i = c
    return Matrix(((a, b, cc, x), (d, e, f, y), (g, h, i, z), (0, 0, 0, 1)))


def shape(kind):
    me, bm = bpy.data.meshes.new(kind), bmesh.new()
    if kind == "Ball":
        bmesh.ops.create_icosphere(bm, subdivisions=4, radius=.5)
    elif kind == "Cylinder":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=.5, radius2=.5, depth=1)
        bm.transform(Matrix.Rotation(math.pi / 2, 4, "Y"))
    else:
        bmesh.ops.create_cube(bm, size=1)
    bm.to_mesh(me)
    bm.free()
    return me


def build(items, shift, cache=None):
    """Puts the items of a dump into the scene, returns the new objects."""
    cache = {} if cache is None else cache
    scene, made = bpy.context.scene.collection, []
    for it in items:
        m = shift @ cf(it["cf"])
        if it["k"] == "prop":
            key = (it["model"], it.get("color"), round(it.get("tr", 0), 1), it.get("glow"), str(it.get("bands")))
            if key not in cache:
                cache[key] = list(solid.meshes(it["model"], it.get("color"), key[2], it.get("glow"), it.get("bands")).values())
            size = Matrix.Diagonal((*it["stretch"], 1)) @ Matrix.Translation(-Vector(it["centre"])) if "stretch" in it else Matrix.Scale(it["scale"], 4)
            meshes, m = cache[key], MI @ m @ size @ M
        else:
            key = (it["shape"], it["color"], it["mat"], round(it["tr"], 1))
            if key not in cache:
                cache[key] = shape(it["shape"])
                cache[key].materials.append(R.material("part", it["color"].upper(), "Neon" if it["mat"] == "Neon" else "SmoothPlastic", it["tr"]))
            meshes, m = [cache[key]], MI @ m @ Matrix.Diagonal((*it["size"], 1))
        for me in meshes:
            ob = bpy.data.objects.new("o", me)
            ob.matrix_world = m
            ob.visible_shadow = not it.get("light")
            if it.get("model", "").startswith("Sky"):  # only a picture around the camera
                ob.visible_shadow = ob.visible_diffuse = ob.visible_glossy = False
            scene.objects.link(ob)
            made.append(ob)
    return made


def main():
    path, world, *rest = sys.argv[1:]
    views = []
    for v in rest:
        if v.endswith(".png"):
            views.append((v, []))
        else:
            views[-1][1].append(float(v))
    data = json.load(open(path))
    order = sorted(data["marks"].items(), key=lambda kv: kv[1])
    i = [k for k, _ in order].index(world)
    hi = order[i + 1][1] - 1 if i + 1 < len(order) else len(data["items"])
    sky, middle = world_sky(world) if world in FAR else (SKY[world], (CENTER.get(world, 0), 6000 if world == "Galaxy" else 0))
    top, horizon, haze, ambient, sun, power = sky
    R.reset()
    R.setup(1280, 720, 12, sun_dir=(46, 0, 150), sun=power, sun_color=sun)
    R.sky(top, horizon, haze, strength=ambient)
    build(data["items"][order[i][1] - 1:hi], Matrix.Translation((-middle[0], 0, -middle[1])))
    for out, n in views:
        if len(n) > 8:
            bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = int(n[7]), int(n[8])
        R.camera(MI @ Vector(n[0:3]), MI @ Vector(n[3:6]), n[6] if len(n) > 6 else 70)
        R.shoot(out)


if __name__ == "__main__":
    main()
