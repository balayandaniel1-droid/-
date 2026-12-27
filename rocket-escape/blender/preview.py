"""python preview.py out.png cols cell Name Name ... ('@Pets' = whole pack). Fits every asset to its cell."""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: must come before mathutils
from mathutils import Vector
from kit import Asset
import render as R
from assets import PACKS
out, cols, px = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
names = []
allp = {k: v for p in PACKS.values() for k, v in p.items()}
for n in sys.argv[4:]:
    names += list(PACKS[n[1:]]) if n[0] == "@" else [n]
rows = math.ceil(len(names) / cols)
R.reset()
R.setup(cols * px, rows * px, 14, sky=("9CC8FF", .9), sun_dir=(48, 0, -30))
total = 0
for i, n in enumerate(names):
    a = Asset(n); allp[n][0](a); ms = a.finish()
    vs = [v.co for m in ms.values() for v in m.vertices]
    lo = Vector([min(v[k] for v in vs) for k in range(3)]); hi = Vector([max(v[k] for v in vs) for k in range(3)])
    t = sum(len(m.polygons) for m in ms.values()); total += t
    s = 8.4 / max((hi - lo).length * .82, .01)
    c = (lo + hi) / 2
    x, z = (i % cols) * 10, -(i // cols) * 10
    from mathutils import Matrix
    rz = Matrix.Rotation(math.radians(28), 4, "Z")
    tilt = Matrix.Rotation(math.radians(14), 4, "X")
    for m in ms.values():
        m.transform(Matrix.Translation((x, 0, z)) @ tilt @ rz @ Matrix.Scale(s, 4) @ Matrix.Translation(-c))
    R.spawn(ms)
    print(f"{n}: {t} tris, size {[round(v, 1) for v in hi - lo]}")
print("total", total)
R.camera(((cols - 1) * 5, -200, -(rows - 1) * 5), ((cols - 1) * 5, 0, -(rows - 1) * 5), ortho=max(cols, rows) * 10)
R.shoot(out)
