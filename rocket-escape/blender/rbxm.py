"""Reads assets/models/*.rbxm (made by a Roblox server, see tools/models.luau), so previews show the very
geometry that is in the game. Needs the packages lz4 and zstandard."""
import struct
import lz4.block
import zstandard


def _chunks(path):
    data, o = open(path, "rb").read(), 32
    while o < len(data):
        name = data[o:o + 4]
        packed, size, _ = struct.unpack("<III", data[o + 4:o + 16])
        o += 16
        raw = data[o:o + (packed or size)]
        o += packed or size
        if packed:
            raw = zstandard.ZstdDecompressor().decompress(raw, max_output_size=size) if raw[:4] == b"\x28\xb5\x2f\xfd" else lz4.block.decompress(raw, uncompressed_size=size)
        yield name, raw


def _words(raw, o, n):
    return [raw[o + i] << 24 | raw[o + n + i] << 16 | raw[o + 2 * n + i] << 8 | raw[o + 3 * n + i] for i in range(n)]


def _ints(raw, o, n):
    return [(w >> 1) ^ -(w & 1) for w in _words(raw, o, n)]


def _floats(raw, o, n):
    return [struct.unpack(">f", struct.pack(">I", w >> 1 | (w & 1) << 31))[0] for w in _words(raw, o, n)]


def _refs(raw, o, n):
    out, v = [], 0
    for d in _ints(raw, o, n):
        v += d
        out.append(v)
    return out


def load(path):
    """{referent: {"class", "parent", property: value}}"""
    shared, classes, items = [], {}, {}
    for name, raw in _chunks(path):
        if name == b"SSTR":
            o = 8
            for _ in range(struct.unpack("<I", raw[4:8])[0]):
                size = struct.unpack("<I", raw[o + 16:o + 20])[0]
                shared.append(raw[o + 20:o + 20 + size])
                o += 20 + size
        elif name == b"INST":
            key, l = struct.unpack("<II", raw[:8])
            o = 8 + l + 1
            n = struct.unpack("<I", raw[o:o + 4])[0]
            classes[key] = _refs(raw, o + 4, n)
            for r in classes[key]:
                items[r] = {"class": raw[8:8 + l].decode(), "parent": -1}
        elif name == b"PROP":
            key, l = struct.unpack("<II", raw[:8])
            prop, kind, o = raw[8:8 + l].decode(), raw[8 + l], 9 + l
            refs = classes[key]
            n = len(refs)
            if kind == 0x1:
                values = []
                for _ in refs:
                    size = struct.unpack("<I", raw[o:o + 4])[0]
                    values.append(raw[o + 4:o + 4 + size])
                    o += 4 + size
                values = [v.decode("utf-8", "replace") if prop == "Name" else v for v in values]
            elif kind == 0x4:
                values = _floats(raw, o, n)
            elif kind == 0xE:
                values = list(zip(*(_floats(raw, o + 4 * n * k, n) for k in range(3))))
            elif kind == 0x10:
                turns = []
                for _ in refs:
                    turns.append(struct.unpack("<9f", raw[o + 1:o + 37]) if raw[o] == 0 else raw[o])
                    o += 37 if raw[o] == 0 else 1
                values = list(zip(zip(*(_floats(raw, o + 4 * n * k, n) for k in range(3))), turns))
            elif kind == 0x1A:
                values = [(raw[o + i], raw[o + n + i], raw[o + 2 * n + i]) for i in range(n)]
            elif kind == 0x1C:
                values = [shared[i] for i in _words(raw, o, n)]
            else:
                continue
            for r, v in zip(refs, values):
                items[r][prop] = v
        elif name == b"PRNT":
            n = struct.unpack("<I", raw[1:5])[0]
            for child, parent in zip(_refs(raw, 5, n), _refs(raw, 5 + 4 * n, n)):
                items[child]["parent"] = parent
        elif name == b"END\0":
            break
    return items


def _stream(b, o):
    n = struct.unpack("<Q", b[o:o + 8])[0]
    o += 8
    out, v = [], 0
    for _ in range(n):
        c = b[o]
        if c < 0x80:
            v += c - 0x80 if c & 0x40 else c
            o += 1
        else:
            d = (c & 0x7F) << 16 | b[o + 1] << 8 | b[o + 2]
            v += d - 0x800000 if d & 0x400000 else d
            o += 3
        out.append(v)
    return out, o


def solid(blob):
    """Points, triangles and the colour of every triangle of a PartOperation."""
    o = blob.index(b"SolidMesh") + 13
    arrays = []
    for width in (3, 3, 2, 3):  # positions, normals, texture coordinates, colours
        n = struct.unpack("<Q", blob[o:o + 8])[0]
        f = struct.unpack(f"<{width * n}f", blob[o + 8:o + 8 + 4 * width * n])
        arrays.append([f[i:i + width] for i in range(0, width * n, width)])
        o += 8 + 4 * width * n
    index, o = _stream(blob, o)
    for _ in range(2):  # normals, texture coordinates
        _, o = _stream(blob, o)
    paint, _ = _stream(blob, o)
    colours = arrays[3]
    return arrays[0], [index[i:i + 3] for i in range(0, len(index), 3)], [colours[paint[i]] for i in range(0, len(paint), 3)]


def model(path):
    """[(part name, transparency, smooth angle, points in the axes of the model, triangles, colours)]"""
    out = []
    for item in load(path).values():
        if item["class"] != "PartOperation":
            continue
        points, tris, colours = solid(item["SolidMeshHolder"])
        (px, py, pz), _ = item["CFrame"]
        k = [a / b for a, b in zip(item["size"], item["InitialSize"])]
        points = [(x * k[0] + px, y * k[1] + py, z * k[2] + pz) for x, y, z in points]
        out.append((item["Name"], item.get("Transparency", 0), item["SmoothingAngle"], points, tris, colours))
    return out
