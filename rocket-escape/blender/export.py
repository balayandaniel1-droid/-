"""python blender/export.py <out.json> [Name ...]
Writes the models as convex solids for tools/models.py. Without names: every model.
Axes: Blender (x, y, z) -> Roblox (-x, z, y), so the front (-Y) becomes -Z."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: must come first
import bmesh
import numpy as np
from kit import Asset, look
from assets import ICONS, PACKS
from outlines import camera

C = np.array(((-1, 0, 0), (0, 0, 1), (0, 1, 0)), dtype=float)


def r(v, n=5):
    return [round(float(x), n) + 0.0 for x in v]


def planes(unit):
    """Faces of the convex hull that do not lie on the unit box: [nx, ny, nz, distance]."""
    bm = bmesh.new()
    for p in unit:
        bm.verts.new(p)
    geom = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    faces = [f for f in geom["geom"] if isinstance(f, bmesh.types.BMFace)]
    out = []
    for f in faces:
        f.normal_update()
        if f.calc_area() < 1e-7:
            continue
        n = np.array(f.normal)
        d = float(n @ np.array(f.verts[0].co))
        side = unit @ n - d
        if side.max() > -side.min():  # looks inwards
            n, d = -n, -d
        if np.abs(n).max() > 1 - 1e-6 and abs(d - .5) < 1e-5:
            continue
        for q in out:
            if q[:3] @ n > 1 - 1e-6 and abs(q[3] - d) < 1e-4:
                break
        else:
            out.append(np.array((*n, d)))
    bm.free()
    return [r(q, 10) for q in out]


def main():
    out, names = sys.argv[1], sys.argv[2:]
    shapes, index, assets = [], {}, {}
    for pack, items in PACKS.items():
        for name, (fn, extra) in items.items():
            if names and name not in names:
                continue
            a = Asset(name)
            fn(a)
            joined = {}  # one solid per material, shading and zone, the colours are painted on it
            for (name_, flat), pieces in a.groups.items():
                hx, material, clear = look(name_)
                for p in pieces:
                    lo, hi = p.pts.min(0), p.pts.max(0)
                    size = np.maximum(hi - lo, 1e-6)
                    unit = np.unique(np.round((p.pts - (lo + hi) / 2) / size, 8), axis=0)
                    key = unit.tobytes()
                    if key not in index:
                        index[key] = len(shapes)
                        shapes.append(planes(unit))
                    row = [index[key], *r(C @ (p.rot @ ((lo + hi) / 2) + p.pos), 9), *r((C @ p.rot).reshape(-1), 10), *r(size, 9), hx]
                    g = joined.setdefault((material, clear, flat, p.zone), {"material": material, "clear": clear, "flat": flat, "pieces": [], "points": []})
                    g["pieces"].append(row)
                    g["points"].append(p.world() @ C.T)
            groups = list(joined.values())
            for g in groups:
                w = np.concatenate(g.pop("points"))
                g["lo"], g["hi"] = r(w.min(0)), r(w.max(0))
            lo = np.min([g["lo"] for g in groups], 0)
            hi = np.max([g["hi"] for g in groups], 0)
            row = {"pack": pack, "lo": r(lo, 3), "hi": r(hi, 3), "groups": groups}
            if a.cut is not None:
                row["cut"] = a.cut
            if pack == "Rockets":
                row["nozzles"] = [r((-x, z, y, q), 3) for x, y, z, q in extra]
            elif extra == "collide":
                row["collide"] = True  # its own shape is solid
            elif extra:
                row["solid"] = [r((-x, z + sz / 2, y, sx, sz, sy), 3) for x, y, z, sx, sy, sz in extra]
            if name in ICONS:
                row["icon"] = r(C @ camera(a), 3)
            assets[name] = row
    with open(out, "w") as h:
        json.dump({"shapes": shapes, "assets": assets}, h, separators=(",", ":"))
    print("shapes", len(shapes), "cuts", sum(map(len, shapes)), "assets", len(assets), "groups", sum(len(a["groups"]) for a in assets.values()), "pieces", sum(len(g["pieces"]) for a in assets.values() for g in a["groups"]))


main()
