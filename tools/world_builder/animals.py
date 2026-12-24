"""Takes the free animals by Quaternius (CC0) and makes them ours: rounds off the cut faces, paints them by hand, keeps their skeleton and moves.
python animals.py <folder with the plain .glb files> <game/world/animals>"""
import json, struct, sys
from pathlib import Path
import numpy as np, trimesh
from wkit import rgb, ss, noise, normals
PAINT = dict(shiba=dict(Main='a97c50', Main_Light='d6c9ab', Black='1b1714', Eyes_White='1b1714', Eyes_Pupil='0c0a09', Eyes_Black='0c0a09'),
             deer=dict(Main='8d7050', Main_Light='c8b691', Main_Dark='5a4836', Hooves='2a221c', Eye_Lighter='85613f', Eye_Black='0c0a09', Eye_White='0c0a09'))
def convert(src, dst, name):
    b = Path(src).read_bytes(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); raw = bytearray(b[28 + n:])
    T = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; K = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)
    def get(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; k = K[a['type']]; t = T[a['componentType']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); st = v.get('byteStride', k * t().itemsize)
        q = np.lib.stride_tricks.as_strided(np.frombuffer(raw, np.uint8, offset=o)[:], (a['count'], k * t().itemsize), (st, 1)).copy().reshape(-1).view(t).reshape(a['count'], k); return q / np.iinfo(t).max if a.get('normalized') else q
    mesh = next(m for m, x in enumerate(j['meshes']) if 'JOINTS_0' in x['primitives'][0]['attributes']); V = []; W = []; F = []; M = []; k = 0; J = 1 + max(int(get(p['attributes']['JOINTS_0']).max()) for p in j['meshes'][mesh]['primitives'])
    for p in j['meshes'][mesh]['primitives']:
        v = get(p['attributes']['POSITION']).astype(float); jn = get(p['attributes']['JOINTS_0']).astype(int); w = get(p['attributes']['WEIGHTS_0']).astype(float); D = np.zeros((len(v), J)); [np.add.at(D, (np.arange(len(v)), jn[:, q]), w[:, q]) for q in range(4)]
        f = get(p['indices']).reshape(-1, 3).astype(int); V.append(v); W.append(D); F.append(f + k); M += [j['materials'][p['material']]['name']] * len(f); k += len(v)
    V = np.vstack(V); W = np.vstack(W); F = np.vstack(F); M = np.array(M); u, inv = np.unique(np.round(V / np.ptp(V) * 20000), axis=0, return_inverse=True); inv = inv.reshape(-1); f1 = np.zeros(len(u), int); f1[inv] = np.arange(len(V)); V = V[f1]; W = W[f1]; F = inv[F]
    ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); F = F[ok]; M = M[ok]
    for _ in range(2):              # round it off, twice, carrying the bone weights along
        A = np.hstack([V, W]); A = np.hstack([A, np.zeros((len(A), -A.shape[1] % 3))]); cols = [trimesh.remesh.subdivide_loop(A[:, i:i + 3], F, iterations=1) for i in range(0, A.shape[1], 3)]
        F = cols[0][1]; A = np.hstack([c[0] for c in cols]); V = A[:, :3]; W = np.clip(A[:, 3:3 + J], 0, None); M = np.repeat(M, 4)
    N = normals(V, F); L = np.ptp(V, axis=0).max(); out = []
    for mat in dict.fromkeys(M):
        fs = F[M == mat]; ids, g = np.unique(fs, return_inverse=True); v = V[ids]; q = v / L; c = rgb(PAINT[name][mat]) * (1 + .10 * noise(q, 26, 3) + .06 * noise(q, 70, 5))[:, None]
        out.append((v, N[ids], np.clip(c * .84 + c.mean(1, keepdims=True) * .16, 0, 1) ** 1.3, W[ids], g.reshape(-1, 3)))
    k = 0; Fs = []
    for o in out: Fs.append(o[4] + k); k += len(o[0])
    v, nn, c, w = [np.vstack([o[i] for o in out]) for i in range(4)]; F = np.vstack(Fs); jn = np.argsort(-w, 1)[:, :4]; w4 = np.take_along_axis(w, jn, 1); w4 /= w4.sum(1, keepdims=True)
    def put(a, ct, typ, norm=False, mm=False):
        while len(raw) % 4: raw.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(raw), byteLength=a.nbytes)); raw.extend(a.tobytes()); A = dict(bufferView=len(j['bufferViews']) - 1, componentType=ct, count=len(a), type=typ)
        if norm: A['normalized'] = True
        if mm: A.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        j['accessors'].append(A); return len(j['accessors']) - 1
    q = v / L; uv = np.stack([np.arctan2(q[:, 0], q[:, 2] + 1e-6) * .2, q[:, 1]], 1)
    j['meshes'][mesh]['primitives'] = [dict(material=0, indices=put(F.reshape(-1).astype(np.uint32), 5125, 'SCALAR'), attributes=dict(POSITION=put(v.astype(np.float32), 5126, 'VEC3', mm=True), NORMAL=put(nn.astype(np.float32), 5126, 'VEC3'),
        COLOR_0=put((np.c_[c, np.ones(len(c))] * 255 + .5).astype(np.uint8), 5121, 'VEC4', True), TEXCOORD_0=put(uv.astype(np.float32), 5126, 'VEC2'), JOINTS_0=put(jn.astype(np.uint8), 5121, 'VEC4'), WEIGHTS_0=put(w4.astype(np.float32), 5126, 'VEC4')))]
    j['materials'] = [dict(name='fur')] ; j['animations'] = [a for a in j['animations'] if '|' not in a['name'] and a['name'] in ('Idle', 'Idle_2', 'Eating', 'Walk', 'Gallop', 'Idle_2_HeadLow', 'Idle_Headlow')]
    for m in j['meshes']:
        for p in m['primitives']: p['material'] = 0
    j['buffers'] = [dict(byteLength=len(raw))]
    while len(raw) % 4: raw.append(0)
    js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); Path(dst).write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(raw)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(raw), 0x004E4942) + bytes(raw)); print(name, len(F), 'triangles', [a['name'] for a in j['animations']])
if __name__ == '__main__':
    for n in PAINT: convert(f'{sys.argv[1]}/{n}.glb', f'{sys.argv[2]}/{n}.glb', n)
