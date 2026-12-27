"""python map_preview.py map.json out.png World  camX camY camZ  tgtX tgtY tgtZ [fov] [w h]
Renders the baked Roblox map (coordinates are Roblox ones, relative to the world's centre)."""
import sys, os, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from kit import Asset
import render as R
from assets import PACKS

SKY = {"Earth": ("5BA8FF", "FFF3DC", 3.0, 1.0), "Moon": ("0B1026", "DDE6FF", 3.6, .7), "Mars": ("E8956A", "FFD2A8", 3.0, .9), "Crystal": ("6A3FC8", "E0C8FF", 2.4, 1.0), "Ice": ("A9D6F8", "F2FBFF", 2.6, .9), "Golden": ("F6C472", "FFE6B0", 3.0, .9), "Galaxy": ("1A0B3C", "E0C8FF", 2.0, 1.0)}
CENTER = {"Earth": 0, "Moon": 4000, "Mars": 8000, "Crystal": 12000, "Ice": 16000, "Golden": 20000}
M = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
MI = M.inverted()


def cf(c):
    x, y, z, a, b, cc, d, e, f, g, h, i = c
    return Matrix(((a, b, cc, x), (d, e, f, y), (g, h, i, z), (0, 0, 0, 1)))


def main():
    path, out, world = sys.argv[1:4]
    nums = [float(v) for v in sys.argv[4:]]
    cam, tgt, fov = nums[0:3], nums[3:6], nums[6] if len(nums) > 6 else 55
    w, h = (int(nums[7]), int(nums[8])) if len(nums) > 8 else (1280, 640)
    data = json.load(open(path))
    order = sorted(data["marks"].items(), key=lambda kv: kv[1])
    i = [k for k, _ in order].index(world)
    lo = order[i][1] - 1
    hi = order[i + 1][1] - 1 if i + 1 < len(order) else len(data["items"])
    O = Vector((CENTER.get(world, 0), 0, 6000 if world == "Galaxy" else 0))
    R.reset()
    sky, sun, power, amb = SKY[world]
    R.setup(w, h, 16, sky=(sky, amb), sun_dir=(48, 0, 150), sun=power, sun_color=sun)
    allp = {k: v for p in PACKS.values() for k, v in p.items()}
    cache = {}
    cube = bpy.data.meshes.new("cube")
    import bmesh
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bm.to_mesh(cube); bm.free()
    cyl = bpy.data.meshes.new("cyl")
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=.5, radius2=.5, depth=1); bm.transform(Matrix.Rotation(math.pi / 2, 4, "Y")); bm.to_mesh(cyl); bm.free()
    shapes = {}
    col = bpy.context.scene.collection
    def add(me, mat):
        ob = bpy.data.objects.new("o", me); ob.matrix_world = mat; col.objects.link(ob)
    shift = Matrix.Translation(-O)
    for it in data["items"][lo:hi]:
        m = shift @ cf(it["cf"])
        if it["k"] == "prop":
            n = it["model"]
            if n not in cache:
                a = Asset(n); allp[n][0](a); cache[n] = a.finish()
                for k, me in cache[n].items():
                    me.materials.append(R.material(k))
            for me in cache[n].values():
                add(me, MI @ m @ Matrix.Scale(it["scale"], 4) @ M)
        else:
            key = (it["shape"], it["color"], it["mat"], it["tr"])
            if key not in shapes:
                me = (cyl if it["shape"] == "Cylinder" else cube).copy()
                mt = "Neon" if it["mat"] == "Neon" else "SmoothPlastic"
                me.materials.append(R.material("part", it["color"].upper(), mt, it["tr"]))
                shapes[key] = me
            add(shapes[key], MI @ m @ Matrix.Diagonal((*it["size"], 1)))
    conv = lambda p: MI @ Vector(p)
    R.camera(conv(cam), conv(tgt), fov)
    R.shoot(out)

main()
