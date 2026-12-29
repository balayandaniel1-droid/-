"""python blender/view.py map.json out.png w h  camX camY camZ  tgtX tgtY tgtZ [fov] [extra.json]   Picture of the city; coordinates are Roblox ones."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
from mathutils import Matrix, Vector
import render as R
import solid
M = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
MI = M.inverted()


def cf(c):
    x, y, z, a, b, cc, d, e, f, g, h, i = c
    return Matrix(((a, b, cc, x), (d, e, f, y), (g, h, i, z), (0, 0, 0, 1)))


def build(items):
    cache = {}
    for it in items:
        m = MI @ cf(it["cf"])
        if it["k"] == "prop":
            key = (it["model"], it.get("paint"))
            if key not in cache:
                cache[key] = []
                for name, me in solid.meshes(it["model"]).items():
                    if it.get("paint") and name.startswith("Paint"):
                        me.materials.clear()
                        me.materials.append(R.material("part", it["paint"].upper(), "SmoothPlastic", 0))
                    cache[key].append(me)
            meshes, m = cache[key], m @ M @ Matrix.Scale(it.get("scale", 1), 4)
        else:
            key = (it["shape"], it["color"], it["mat"], it["tr"])
            if key not in cache:
                me, bm = bpy.data.meshes.new("b"), bmesh.new()
                if it["shape"] == "Block":
                    bmesh.ops.create_cube(bm, size=1)
                elif it["shape"] == "Cylinder":
                    bmesh.ops.create_cone(bm, cap_ends=True, segments=32, radius1=.5, radius2=.5, depth=1, matrix=Matrix.Rotation(math.pi / 2, 4, "Y"))
                else:
                    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=.5)
                bm.to_mesh(me)
                me.materials.append(R.material("part", it["color"].upper(), "Neon" if it["mat"] == "Neon" else "SmoothPlastic", it["tr"]))
                cache[key] = [me]
            meshes, m = cache[key], m @ Matrix.Diagonal((*it["size"], 1))
        for me in meshes:
            ob = bpy.data.objects.new("o", me)
            ob.matrix_world = m
            bpy.context.scene.collection.objects.link(ob)


def main():
    path, out, w, h, *n = sys.argv[1:]
    extra = [a for a in n if a.endswith(".json")]
    n = [float(a) for a in n if not a.endswith(".json")]
    R.reset()
    R.setup(int(w), int(h), 12, sun_dir=(52, 0, 215), sun=3.0, sun_color="FFE2B8")
    R.sky("5FA9CF", "F6DDBB", 1500, near=220, most=.8, strength=.8)
    items = json.load(open(path))
    for e in extra:
        items += json.load(open(e))
    build(items)
    R.camera(MI @ Vector(n[:3]), MI @ Vector(n[3:6]), n[6] if len(n) > 6 else 60)
    R.shoot(out)


main()
