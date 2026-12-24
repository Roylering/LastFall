"""Reads inside.json (tests/world_pictures.tscn -- <folder> inside) and says how deep hands, forearms and tools sit in a villager's body.
Usage: python3 inside.py <folder>"""
import sys, json, struct, numpy as np
from pathlib import Path
D = json.load(open(Path(sys.argv[1]) / 'inside.json')); O = Path(__file__).parent / 'out'
def glb(p):
    b = p.read_bytes(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); B = b[28 + n:]; out = {}
    def acc(i): a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(B, {5126: '<f4', 5125: '<u4', 5123: '<u2', 5121: 'u1'}[a['componentType']], a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
    for nd in j['nodes']:
        if 'mesh' not in nd: continue
        T = []
        for pr in j['meshes'][nd['mesh']]['primitives']:
            if j['materials'][pr['material']]['name'] in ('cloth', 'skin'): v = acc(pr['attributes']['POSITION'])[:, :3]; T.append(v[acc(pr['indices'])[:, 0].reshape(-1, 3)])
        out[nd.get('name', '')] = np.concatenate(T).astype(np.float32) if T else np.zeros((0, 3, 3), np.float32)
    return out
def winding(P, T):
    w = np.zeros(len(P), np.float32)
    for i in range(0, len(P), 400):
        a, b, c = (T[None, :, k] - P[i:i + 400, None] for k in range(3)); la, lb, lc = (np.linalg.norm(x, axis=2) for x in (a, b, c)); w[i:i + 400] = (2 * np.arctan2(np.einsum('ijk,ijk->ij', a, np.cross(b, c)), la * lb * lc + (a * b).sum(2) * lc + (b * c).sum(2) * la + (c * a).sum(2) * lb)).sum(1) / (4 * np.pi)
    return w
from scipy.spatial import cKDTree
total = 0
for who, parts in D.items():
    M = glb(O / f'v_{who}.glb'); bad = {}
    for part, L in parts.items():
        T = M[f'v_{who}_{part}']; P = np.array([l[2:] for l in L], np.float32); lo, hi = T.reshape(-1, 3).min(0), T.reshape(-1, 3).max(0); k = np.where(((P > lo) & (P < hi)).all(1))[0]
        if not len(k): continue
        w = np.abs(winding(P[k], T)); tree = cKDTree(np.r_[T.reshape(-1, 3), T.mean(1)]); d = tree.query(P[k])[0]
        for i, wi, di in zip(k, w, d):
            if wi > .5 and di > .012: key = f'{L[i][0]} in {part}'; bad[key] = max(bad.get(key, (0, 0)), (round(float(di), 3), L[i][1]))
    total += len(bad); print(who, 'inside (depth in metres, at second):', bad or 'nothing')
print('PASS' if not total else 'FAIL')
