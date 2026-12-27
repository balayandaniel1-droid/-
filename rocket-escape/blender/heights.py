"""python blender/heights.py : heights of the built grounds for map/build.luau, saved as map/heights.json.

A slice of a ground is measured on a grid of radii and angles: {name: {deg, step, turns, rows[radius][angle]}}, in tenths of a stud."""
import json
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rbxm

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STEP, TURNS = 6, 24
SLICES = {"EarthGround": 45, **{f"{w}Ground{k}": 60 for w in ("Moon", "Mars", "Crystal", "Ice", "Golden") for k in ("", "2")}}


def measure(name, deg):
    points, faces = [], []
    for _, _, _, pts, tris, _ in rbxm.model(f"{ROOT}/assets/models/{name}.rbxm"):
        faces += [[i + len(points) for i in t] for t in tris]
        points += pts
    p, f = np.array(points), np.array(faces)
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    det = (b[:, 2] - c[:, 2]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 2] - c[:, 2])
    ok = abs(det) > 1e-3
    a, b, c, det = a[ok], b[ok], c[ok], det[ok]
    rows = []
    for r in range(0, 360, STEP):
        row = []
        for k in range(TURNS + 1):
            t = np.radians((k / TURNS - .5) * deg * .998)
            x, z = r * np.sin(t), r * np.cos(t)
            u = ((b[:, 2] - c[:, 2]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (z - c[:, 2])) / det
            v = ((c[:, 2] - a[:, 2]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (z - c[:, 2])) / det
            hit = (u >= -1e-4) & (v >= -1e-4) & (u + v <= 1 + 1e-4)
            row.append(round(float((u * a[:, 1] + v * b[:, 1] + (1 - u - v) * c[:, 1])[hit].max()) * 10) if hit.any() else -999)
        rows.append(row)
    return {"deg": deg, "step": STEP, "turns": TURNS, "rows": rows}


if __name__ == "__main__":
    with open(f"{ROOT}/map/heights.json", "w") as file:
        json.dump({name: measure(name, deg) for name, deg in SLICES.items()}, file, separators=(",", ":"))
