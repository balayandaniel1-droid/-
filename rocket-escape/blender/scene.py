"""python blender/scene.py scene.json out.png [w h]
Draws the world as the game's camera sees it. The scenes come from `RE_SCENE=<dir> lune run tests/client`.
Particles, beams and trails are not drawn."""
import sys, os, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Matrix, Vector
from kit import Asset
import render as R
from assets import PACKS

SKY = {"Earth": ("5BA8FF", "FFF3DC", 3.0, 1.0), "Sky": ("6FB6FF", "FFF3DC", 3.0, 1.0), "Space": ("141A3E", "FFFFFF", 3.2, 1.6)}
M = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
MI = M.inverted()


def cf(c):
    x, y, z, a, b, cc, d, e, f, g, h, i = c
    return Matrix(((a, b, cc, x), (d, e, f, y), (g, h, i, z), (0, 0, 0, 1)))


def main():
    data = json.load(open(sys.argv[1])); out = sys.argv[2]
    w, h = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (960, 540)
    sky, sun, power, amb = SKY[data["look"]]
    R.reset(); R.setup(w, h, 12, sky=(sky, amb), sun_dir=(48, 0, 150), sun=power, sun_color=sun)
    everything = {k: v for p in PACKS.values() for k, v in p.items()}
    camera = cf(data["camera"]); origin = camera.translation.copy(); shift = Matrix.Translation(-origin)
    look = -(camera.to_3x3() @ Vector((0, 0, 1)))
    col = bpy.context.scene.collection
    shapes, cache = {}, {}
    def base(shape):
        bm = bmesh.new()
        if shape == "Ball": bmesh.ops.create_icosphere(bm, subdivisions=4, radius=.5)
        elif shape == "Cylinder": bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=.5, radius2=.5, depth=1); bm.transform(Matrix.Rotation(math.pi / 2, 4, "Y"))
        else: bmesh.ops.create_cube(bm, size=1)
        me = bpy.data.meshes.new(shape); bm.to_mesh(me); bm.free(); return me
    drawn = 0
    for it in data["items"]:
        m = shift @ cf(it["cf"]); far = m.translation.length
        if far > 40 and m.translation.normalized().dot(look) < 0.2 and far > 260: continue
        if it["k"] == "prop":
            n = it["model"]
            if n not in cache:
                a = Asset(n); everything[n][0](a); cache[n] = a.finish()
                for k, me in cache[n].items(): me.materials.append(R.material(k))
            for me in cache[n].values():
                ob = bpy.data.objects.new("o", me); ob.matrix_world = MI @ m @ Matrix.Scale(it["scale"], 4) @ M; col.objects.link(ob)
        else:
            key = (it["shape"], it["color"], it["mat"], round(it["tr"], 1))
            if key not in shapes:
                me = base(it["shape"]); me.materials.append(R.material("part", it["color"].upper(), "Neon" if it["mat"] == "Neon" else "SmoothPlastic", it["tr"])); shapes[key] = me
            ob = bpy.data.objects.new("o", shapes[key]); ob.matrix_world = MI @ m @ Matrix.Diagonal((*it["size"], 1)); col.objects.link(ob)
        drawn += 1
    R.camera(Vector((0, 0, 0)), MI @ (look * 10), data["fov"])
    cam = bpy.context.scene.camera
    # Roblox cameras look along -Z with Y up, and so do Blender's.
    cam.matrix_world = MI @ (shift @ camera)
    cam.data.sensor_fit = "VERTICAL"; cam.data.angle_y = math.radians(data["fov"]); cam.data.clip_end = 20000
    print("drawn", drawn)
    R.shoot(out)


main()
