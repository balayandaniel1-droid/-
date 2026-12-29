"""python blender/preview.py out.png cols cell Name Name ... ('@Pets' = a whole pack, --game = geometry of assets/models)
Fits every model to its cell."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: must come before mathutils
from mathutils import Matrix, Vector
from kit import Asset
import render as R
from assets import PACKS

args = [a for a in sys.argv[1:] if a != "--game"]
game = "--game" in sys.argv
out, cols, px = args[0], int(args[1]), int(args[2])
every = {k: v for p in PACKS.values() for k, v in p.items()}
names = []
for n in args[3:]:
    names += list(PACKS[n[1:]]) if n[0] == "@" else [n]
rows = math.ceil(len(names) / cols)
R.reset()
R.setup(cols * px, rows * px, 14, sky=("9CC8FF", .9), sun_dir=(48, 0, -30))
if game:
    import solid
for i, n in enumerate(names):
    if game:
        ms = solid.meshes(n)
    else:
        a = Asset(n)
        every[n][0](a)
        ms = a.finish()
    vs = [v.co for m in ms.values() for v in m.vertices]
    lo, hi = Vector([min(v[k] for v in vs) for k in range(3)]), Vector([max(v[k] for v in vs) for k in range(3)])
    s = 8.4 / max((hi - lo).length * .82, .01)
    x, z = (i % cols) * 10, -(i // cols) * 10
    turn = Matrix.Translation((x, 0, z)) @ Matrix.Rotation(math.radians(14), 4, "X") @ Matrix.Rotation(math.radians(28), 4, "Z") @ Matrix.Scale(s, 4) @ Matrix.Translation(-(lo + hi) / 2)
    for m in ms.values():
        m.transform(turn)
    R.spawn(ms)
R.camera(((cols - 1) * 5, -200, -(rows - 1) * 5), ((cols - 1) * 5, 0, -(rows - 1) * 5), ortho=max(cols, rows) * 10)
R.shoot(out)
