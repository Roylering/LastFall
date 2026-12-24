"""Shared tools for building the world: meshes, ink strokes, and a GLB writer.

A piece has up to three kinds of surface, told apart by material name in the game (scripts/world_look.gd):
  paint   solid shapes. Vertex colour = colour, alpha = how much moss and dust may settle on it
  leaf    leaves and grass blades
  stroke  brush lines. Every line is stored as a centre line plus a sideways direction, and the shader
          gives it its width, so a line is equally thick on a small rock and on a big one
Frame: x east, y up, z south. Metres.
"""
import json, struct, sys
from pathlib import Path
import numpy as np
from scipy.interpolate import CubicSpline
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "ronin_builder"))
import sdf
from sdf import smin, smax, ell, cap, rbox, ss, mc, normals

def rgb(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) / 255 for i in (0, 2, 4)])
def unit(v): v = np.asarray(v, float); return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def octa(n):
    """A direction packed into two numbers (UV2 in the shaders)."""
    n = np.asarray(n, float); n = n / np.maximum(np.abs(n).sum(1, keepdims=True), 1e-9); o = n[:, :2].copy(); b = n[:, 2] < 0
    s = np.where(o >= 0, 1., -1.); o[b] = ((1 - np.abs(n[:, [1, 0]])) * s)[b]; return o * .5 + .5
def noise(p, s, seed=0):
    p = np.asarray(p) * s + seed * 7.3
    return (np.sin(p[..., 0] + 1.7 * np.sin(p[..., 1] * .8 + seed)) + np.sin(p[..., 1] * 1.3 + 1.5 * np.sin(p[..., 2] * .9)) + np.sin(p[..., 2] * 1.1 + 1.6 * np.sin(p[..., 0] * .7))) / 3
def turn(axis, deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a)
    return np.array({'x': [[1, 0, 0], [0, c, -s], [0, s, c]], 'y': [[c, 0, s], [0, 1, 0], [-s, 0, c]], 'z': [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis], float)

class Piece:
    def __init__(self, name): self.name = name; self.s = {}
    def _put(self, kind, **a):
        self.s.setdefault(kind, []).append(a)
    # ---- solid shapes
    def solid(self, v, F, color, soft=True, wet=1., kind='paint', ink=None, stain=None, what=0):
        """soft: rounded shading. Otherwise every face is flat and the ink still closes at the corners.
        stain = how much of a second surface shows (above .5 it does), what = which: 1 new straw, 2 bare clay, 3 bare wood, 4 pale plaster."""
        v = np.asarray(v, float); F = np.asarray(F); sm = normals(v, F) if ink is None else ink
        c = np.broadcast_to(np.asarray(color, float), (len(v), 3)) if np.ndim(color) < 2 else np.asarray(color, float)
        w = np.broadcast_to(np.asarray(wet, float), (len(v),))
        uv = np.zeros((len(v), 2)); uv[:, 1] = what / 4.
        if stain is not None: uv[:, 0] = stain
        if soft: self._put(kind, v=v, n=normals(v, F), c=np.c_[c, w], uv=uv, uv2=octa(sm), F=F)
        else:
            q = F.reshape(-1); fn = unit(np.cross(v[F[:, 1]] - v[F[:, 0]], v[F[:, 2]] - v[F[:, 0]]))
            self._put(kind, v=v[q], n=np.repeat(fn, 3, 0), c=np.c_[c[q], w[q]], uv=uv[q], uv2=octa(sm[q]), F=np.arange(len(q)).reshape(-1, 3))
    def box(self, at, size, color, M=None, bend=0., wet=1., rough=0., seed=0, taper=1.):
        """A beam or board: slightly uneven, never a perfect box. size = full lengths. bend sags the long side."""
        size = np.asarray(size, float); L = int(np.argmax(size)); k = 5 if bend or rough else 2
        t = np.linspace(-.5, .5, k); a, b = [i for i in range(3) if i != L]; V = []
        r = np.random.default_rng(seed + int(abs(np.sum(at)) * 1000) % 9973)
        for x in t:
            for i, j in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)):
                p = np.zeros(3); p[L] = x; g = 1 + (taper - 1) * (x + .5); p[a] = i * g; p[b] = j * g; p *= size
                if rough: p[[a, b]] += r.normal(0, rough, 2)
                p[1] -= bend * (1 - (2 * x) ** 2) * (1 if L != 1 else 0); V.append(p)
        F = []
        for s in range(k - 1):
            for q in range(4):
                A = s * 4 + q; B = s * 4 + (q + 1) % 4; F += [[A, B, A + 4], [B, B + 4, A + 4]]
        e = (k - 1) * 4; F += [[0, 2, 1], [0, 3, 2], [e, e + 1, e + 2], [e, e + 2, e + 3]]; V = np.array(V); F = np.array(F)
        if np.einsum('ij,ij->i', V[F[:, 0]], np.cross(V[F[:, 1]], V[F[:, 2]])).sum() < 0: F = F[:, ::-1]
        sm = unit(np.sign(V) * np.where(np.abs(V) > .3 * size, 1, 0) + 1e-6 * V); sm[:, L] *= (np.abs(V[:, L]) > .49 * size[L]); sm = unit(sm)
        if M is not None: V = V @ np.asarray(M).T; sm = sm @ np.asarray(M).T
        col = np.asarray(color, float); col = col * (1 + r.normal(0, .035)) if np.ndim(col) < 2 else col
        self.solid(V + np.asarray(at, float), F, np.clip(col, 0, 1), soft=False, wet=wet, ink=sm)
    def beam(self, a, b, w, h, color, bend=0., wet=1., rough=0., up=(0, 1, 0), seed=0):
        """A squared timber from a to b, w wide and h high."""
        a = np.asarray(a, float); b = np.asarray(b, float); d = b - a; L = np.linalg.norm(d); x = d / L; z = np.cross(x, up)
        if np.linalg.norm(z) < 1e-3: z = np.cross(x, (0, 0, 1.))
        z = unit(z); y = np.cross(z, x); self.box((a + b) / 2, (L, h, w), color, np.stack([x, y, z], 1), bend, wet, rough, seed)
    def pole(self, pts, r, color, side=7, wet=1., soft=True, seed=None, knobs=0., cap_ends=True):
        """A round log or branch along points; r may be one number or one per point."""
        pts = np.asarray(pts, float); r = np.broadcast_to(r, (len(pts),)).astype(float); T = unit(np.gradient(pts, axis=0))
        u = np.array([0, 1., 0]) if abs(T[0][1]) < .9 else np.array([1., 0, 0]); B = unit(np.cross(T[0], u)); V = []; N = []
        for i in range(len(pts)):
            B = unit(B - T[i] * (B @ T[i])); C = np.cross(T[i], B); a = np.linspace(0, 2 * np.pi, side, endpoint=False)
            k = 1 + (knobs * np.sin(3 * a + i * 1.3 + (seed or 0)) if knobs else 0)
            V.append(pts[i] + (r[i] * k)[:, None] * (np.cos(a)[:, None] * B + np.sin(a)[:, None] * C) if knobs else pts[i] + r[i] * (np.cos(a)[:, None] * B + np.sin(a)[:, None] * C))
        V = np.vstack(V); F = []; n = len(pts)
        for i in range(n - 1):
            for j in range(side): A = i * side + j; Bq = i * side + (j + 1) % side; F += [[A, A + side, Bq], [Bq, A + side, Bq + side]]
        if cap_ends:
            V = np.vstack([V, pts[0], pts[-1]])
            for j in range(side): F += [[n * side, j, (j + 1) % side], [n * side + 1, (n - 1) * side + (j + 1) % side, (n - 1) * side + j]]
        F = np.array(F); c = V.mean(0); a_, b_, d_ = V[F[:, 0]] - c, V[F[:, 1]] - c, V[F[:, 2]] - c
        if np.einsum('ij,ij->i', a_, np.cross(b_, d_)).sum() < 0: F = F[:, ::-1]
        col = np.asarray(color, float)
        if col.ndim == 2 and len(col) == n: col = np.vstack([np.repeat(col, side, 0)] + ([col[:1], col[-1:]] if cap_ends else []))
        self.solid(V, F, col, soft=soft, wet=wet); return V
    # ---- ink
    def line(self, pts, width=1., nrm=(0, 1, 0), lift=.004, taper=True, tone=0.):
        """A brush line; it also remembers its own length, so it can step back when it gets small on screen. width 1 = a normal ink line. nrm = which way the surface faces there. tone 0 = black ink, 1 = washed out."""
        pts = np.asarray(pts, float); k = max(len(pts), 6 if taper else 2)
        if k != len(pts):
            t = np.linspace(0, 1, len(pts)); tt = np.linspace(0, 1, k); pts = CubicSpline(t, pts)(tt) if len(pts) > 3 else np.stack([np.interp(tt, t, pts[:, i]) for i in range(3)], 1)
        nn = unit(np.broadcast_to(np.asarray(nrm, float), pts.shape)); T = np.gradient(pts, axis=0); S = unit(np.cross(nn, T)); t = np.linspace(0, 1, k)
        w = width * (np.interp(t, [0, .12, .4, .8, 1], [.25, .95, 1, .6, .05]) if taper else np.ones(k)); p = pts + nn * lift
        V = np.repeat(p, 2, 0); uv = np.zeros((2 * k, 2)); uv[::2, 0] = w; uv[1::2, 0] = -w; uv[:, 1] = tone; F = []
        for i in range(k - 1): A = 2 * i; F += [[A, A + 1, A + 2], [A + 1, A + 3, A + 2]]
        self._put('stroke', v=V, n=np.repeat(nn, 2, 0), c=np.full((2 * k, 4), min(np.linalg.norm(np.diff(pts, axis=0), axis=1).sum() / 4., 1.)), uv=uv, uv2=octa(np.repeat(S, 2, 0)), F=np.array(F))
    # ---- copies
    def add(self, other, at=(0, 0, 0), M=None, scale=1., tint=1.):
        M = np.eye(3) if M is None else np.asarray(M, float); S = M * scale; flip = np.linalg.det(M) < 0
        def back(o):
            f = o * 2 - 1; n = np.c_[f, 1 - np.abs(f).sum(1)]; t = np.clip(-n[:, 2], 0, None); n[:, :2] += np.where(n[:, :2] >= 0, -1, 1) * t[:, None]; return unit(n)
        for kind, L in other.s.items():
            for a in L:
                b = dict(a); b['v'] = a['v'] @ S.T + np.asarray(at, float); b['n'] = unit(a['n'] @ M.T)
                if 'uv2' in a and kind != 'leaf': b['uv2'] = octa(back(a['uv2']) @ M.T)
                if flip: b['F'] = a['F'][:, ::-1]
                if kind != 'stroke': b['c'] = np.c_[np.clip(a['c'][:, :3] * tint, 0, 1), a['c'][:, 3]]
                self._put(kind, **b)
        return self
    def bounds(self):
        v = np.vstack([a['v'] for L in self.s.values() for a in L]); return v.min(0), v.max(0)
    def tris(self): return {k: int(sum(len(a['F']) for a in L)) for k, L in self.s.items()}

def save(path, pieces):
    """Writes pieces to one GLB, one node per piece."""
    buf = bytearray(); views = []; acc = []; mats = [dict(name=n, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=1)) for n in ('paint', 'leaf', 'stroke', 'ground', 'glow', 'distant', 'cloth', 'skin', 'mark')]; mi = dict(paint=0, leaf=1, stroke=2, ground=3, glow=4, distant=5, cloth=6, skin=7, mark=8)
    def put(a, ct, typ, target=None, mm=False, norm=False):
        while len(buf) % 4: buf.append(0)
        o = len(buf); b = a.tobytes(); buf.extend(b); v = dict(buffer=0, byteOffset=o, byteLength=len(b))
        if target: v['target'] = target
        views.append(v); A = dict(bufferView=len(views) - 1, componentType=ct, count=len(a), type=typ)
        if mm: A['min'] = a.min(0).tolist(); A['max'] = a.max(0).tolist()
        if norm: A['normalized'] = True
        acc.append(A); return len(acc) - 1
    nodes = []; meshes = []
    for p in pieces if isinstance(pieces, (list, tuple)) else [pieces]:
        prims = []
        for kind, L in p.s.items():
            k = 0; F = []
            for a in L: F.append(a['F'] + k); k += len(a['v'])
            cat = lambda key, d: np.vstack([np.asarray(a.get(key, np.zeros((len(a['v']), d))), float) for a in L])
            F = np.vstack(F); at = dict(POSITION=put(cat('v', 3).astype(np.float32), 5126, 'VEC3', 34962, True), NORMAL=put(unit(cat('n', 3)).astype(np.float32), 5126, 'VEC3', 34962),
                COLOR_0=put((np.clip(cat('c', 4), 0, 1) * 255 + .5).astype(np.uint8), 5121, 'VEC4', 34962, norm=True), TEXCOORD_0=put(cat('uv', 2).astype(np.float32), 5126, 'VEC2', 34962), TEXCOORD_1=put(cat('uv2', 2).astype(np.float32), 5126, 'VEC2', 34962))
            it = (np.uint16, 5123) if k < 65536 else (np.uint32, 5125); prims.append(dict(attributes=at, indices=put(F.reshape(-1).astype(it[0]), it[1], 'SCALAR', 34963), material=mi[kind]))
        meshes.append(dict(name=p.name, primitives=prims)); nodes.append(dict(name=p.name, mesh=len(meshes) - 1))
    G = dict(asset=dict(version='2.0', generator='Last Fall world builder'), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, materials=mats, accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(buf))])
    while len(buf) % 4: buf.append(0)
    js = json.dumps(G, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4); path = Path(path); path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(buf)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(buf), 0x004E4942) + bytes(buf))

def isolines(v, F, val):
    """Lines on a mesh where val crosses zero, as lists of points."""
    seg = {}; pt = {}
    for t in F[(val[F].min(1) < 0) & (val[F].max(1) >= 0)]:
        ks = []
        for i, j in ((0, 1), (1, 2), (2, 0)):
            a, b = int(t[i]), int(t[j])
            if (val[a] < 0) != (val[b] < 0):
                k = (min(a, b), max(a, b)); q = val[k[0]] / (val[k[0]] - val[k[1]]); pt[k] = v[k[0]] + (v[k[1]] - v[k[0]]) * q; ks.append(k)
        if len(ks) == 2: seg.setdefault(ks[0], []).append(ks[1]); seg.setdefault(ks[1], []).append(ks[0])
    out = []; seen = set()
    for s in sorted(seg, key=lambda k: len(seg[k])):
        if s in seen: continue
        L = [s]; seen.add(s)
        while True:
            n = [k for k in seg[L[-1]] if k not in seen]
            if not n: break
            seen.add(n[0]); L.append(n[0])
        if len(L) > 3: out.append(np.array([pt[k] for k in L]))
    return out
