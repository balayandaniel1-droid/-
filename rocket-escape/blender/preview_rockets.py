import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Asset, at
import render as R
from rockets import ROCKETS
out = sys.argv[1]
R.reset()
R.setup(1800, 1100, 20, sky=("9CC8FF", .9), sun_dir=(48, 0, -30))
x = 0
tris = {}
for i, (n, (fn, noz)) in enumerate(ROCKETS.items()):
    a = Asset(n); fn(a); ms = a.finish()
    tris[n] = (sum(len(m.polygons) for m in ms.values()), len(ms))
    R.spawn(ms, ((i % 8) * 20 - 70 + (10 if i >= 8 else 0), 0 if i < 8 else 14, -(i // 8) * 36), 25)
print(tris)
R.camera((0, -210, 22), (0, 0, -6), 24)
R.shoot(out)
