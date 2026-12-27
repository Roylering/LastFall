"""Rounds the numbers in the character models to what can be seen, so that they pack smaller:
positions to 1/65536 m (0.008 mm at most), directions to 1/8192, bone weights to 1/16384, weave to 1/65536.
The order of corners and triangles, colours and bones stay as they are. Running it twice changes nothing.

    python tools/round_glb.py                      all models in game/characters and game/world/animals
    python tools/round_glb.py game/characters/armor/heron.glb ...

Run it after building a character or an armor, before Godot imports it and before whole.gd."""
import glob, json, os, struct, sys
import numpy as np

STEP = {"POSITION": 65536, "NORMAL": 8192, "WEIGHTS_0": 16384, "TEXCOORD_0": 65536}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def smaller(path):
    d = bytearray(open(path, "rb").read())
    n = struct.unpack_from("<I", d, 12)[0]
    j = json.loads(d[20:20 + n])
    start = 20 + n + 8
    done, worst = set(), 0.0
    for m in j["meshes"]:
        for p in m["primitives"]:
            for group in [p["attributes"]] + p.get("targets", []):
                for name, a in group.items():
                    acc = j["accessors"][a]
                    if name not in STEP or acc["componentType"] != 5126 or a in done or "sparse" in acc:
                        continue
                    done.add(a)
                    view = j["bufferViews"][acc["bufferView"]]
                    assert view.get("byteStride", 0) in (0, 4 * WIDE[acc["type"]]), "corners are not stored one after the other"
                    x = np.frombuffer(d, np.float32, acc["count"] * WIDE[acc["type"]], start + view.get("byteOffset", 0) + acc.get("byteOffset", 0))
                    y = (np.round(x.astype(np.float64) * STEP[name]) / STEP[name]).astype(np.float32) + np.float32(0)
                    if name == "POSITION":
                        worst = max(worst, float(np.abs(x - y).max(initial=0)))
                        q = y.reshape(-1, 3)
                        if "min" in acc:
                            acc["min"], acc["max"] = [float(v) for v in q.min(0)], [float(v) for v in q.max(0)]
                    x.setflags(write=True) if not x.flags.writeable else None
                    x[:] = y
    head = json.dumps(j, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    body = bytes(d[20 + n:])
    out = struct.pack("<III", 0x46546C67, 2, 20 + len(head) + len(body)) + struct.pack("<II", len(head), 0x4E4F534A) + head + body
    if out != bytes(d):
        open(path, "wb").write(out)
    return worst


if __name__ == "__main__":
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game")
    files = sys.argv[1:] or sorted(glob.glob(root + "/characters/**/*.glb", recursive=True) + glob.glob(root + "/world/animals/*.glb"))
    for f in files:
        print("%-24s moved at most %.4f mm" % (os.path.basename(f), smaller(f) * 1000))
