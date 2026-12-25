"""The four master rocks. Every rock in the world is one of these, turned, scaled and sunk into the ground.
Cut like the rocks in ink paintings: flat faces struck off with an axe, and short 'axe-cut' brush strokes hanging from the edges."""
import numpy as np
from scipy.spatial import HalfspaceIntersection
from wkit import *

STONE = rgb('9d998f')

def chunk(c, half, n, seed, flat=(), lo=.70, tilt=.0):
    """Planes of one block: directions spread over a ball, each struck off at its own depth. flat = extra planes (direction, distance)."""
    r = np.random.default_rng(seed); i = np.arange(n) + .5; ph = np.arccos(1 - 2 * i / n); th = np.pi * (1 + 5 ** .5) * i + r.uniform(0, 6)
    N = unit(np.stack([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)], 1) + r.normal(0, .22, (n, 3))); h = np.asarray(half, float)
    D = np.linalg.norm(N * h, axis=1) * r.uniform(lo, .98, n)
    for d, w in flat: N = np.vstack([N, unit(d)]); D = np.r_[D, w]
    return dict(N=N, D=D, c=np.asarray(c, float))

def dist(ch, p, k):
    d = None
    for n, w in zip(ch['N'], ch['D']):
        e = ((p - ch['c'].astype(np.float32)) @ n.astype(np.float32)) - w; d = e if d is None else smax(d, e, k)
    return d

def rock(name, chunks, size, tris, seed, k=.016, cracks=(), cuts=1., lines=1., quiet=False):
    """size = longest side; k = how blunt the edges are."""
    r = np.random.default_rng(seed); K = k * size
    def parts(p): return [dist(c, p, K) for c in chunks]
    def f(p):
        ds = parts(p); d = ds[0]
        for e in ds[1:]: d = np.minimum(d, e)
        d = d + size * (.006 * noise(p, 9 / size, seed) + .0035 * noise(p, 23 / size, seed + 3))
        for a, n, w, dep in [c for c in cracks if c[2] > .015]:         # wedge-shaped splits: w wide at the surface, closing inside
            a = np.asarray(a, np.float32); n = unit(n).astype(np.float32); q = np.abs((p - a) @ n + size * .010 * noise(p, 11 / size, seed + 5)) - np.clip(w * (1 + d / dep), 0, w); d = smax(d, -q, K * .5)
        return d
    pad = size * .08; lo = np.min([c['c'] - np.abs(c['D']).max() for c in chunks], 0); hi = np.max([c['c'] + np.abs(c['D']).max() for c in chunks], 0)
    # shrink the box to the rock
    g = np.stack(np.meshgrid(*[np.linspace(lo[i], hi[i], 40) for i in range(3)], indexing='ij'), -1).astype(np.float32); ins = g[f(g) < size * .03]; lo, hi = ins.min(0) - pad, ins.max(0) + pad
    v, F = mc(f, lo, hi, size / 105, tris); v = v.astype(float); n = normals(v, F)
    # colour: warm and cool stone, lighter struck edges, dark cracks. Moss and dust come from the shader.
    wide = f((v + n * size * .045).astype(np.float32)) / (size * .045); hollow = ss(.92, .45, wide); proud = ss(.97, 1.0, wide) * ss(.0, .4, noise(v, 14 / size, seed + 9) + .5)
    b = noise(v, 5 / size, seed + 1); c = STONE * (1 + .07 * b)[:, None] * (1 - .42 * hollow)[:, None]; c = c * (1 + np.outer(noise(v, 3 / size, seed + 2), [.03, .0, -.035]))
    P = Piece(name); P.solid(v, F, np.clip(c, 0, 1), wet=1 - .5 * hollow)
    def onto(q, steps=14):
        q = q.astype(np.float32); e = size * .004
        for _ in range(steps):
            d = f(q); gr = np.stack([f(q + np.eye(3, dtype=np.float32)[i] * e) - d for i in range(3)], -1); gr = unit(gr); q = q - (gr * np.clip(d, -size * .02, size * .02)[..., None] * .8).astype(np.float32)
        return q.astype(float), gr
    # ink along the struck edges
    faces = []
    for ci, ch in enumerate(chunks):
        hs = HalfspaceIntersection(np.c_[ch['N'], -ch['D']], np.zeros(3)); V = hs.intersections + ch['c']; on = np.abs((V - ch['c']) @ ch['N'].T - ch['D']) < 1e-6 * size + 1e-7
        for i in range(len(ch['N'])):
            for j in range(i + 1, len(ch['N'])):
                e = np.where(on[:, i] & on[:, j])[0]
                if len(e) < 2: continue
                a, b_ = V[e[0]], V[e[-1]]; L = np.linalg.norm(b_ - a); ang = np.degrees(np.arccos(np.clip(ch['N'][i] @ ch['N'][j], -1, 1)))
                if L < size * .07 or ang < 24 or r.uniform() > lines * np.interp(ang, [24, 60], [.45, .95]): continue
                if r.uniform() < .5: a, b_ = b_, a
                u0, u1 = r.uniform(0, .10), r.uniform(.62, 1.0); q = a + (b_ - a) * np.linspace(u0, u1, 9)[:, None]; w, gr = onto(q)
                keep = np.linalg.norm(w - q, axis=1) < size * .05
                if keep.all() and np.linalg.norm(w[-1] - w[0]) > size * .13: P.line(w, np.interp(ang, [24, 80], [.75, 1.35]) * r.uniform(.8, 1.2), gr, lift=size * .0015)
            poly = V[on[:, i]]
            if len(poly) >= 3: faces.append((ch['N'][i], poly, ci))
    # where two blocks meet, and round the splits
    if len(chunks) > 1:
        ds = np.stack(parts(v.astype(np.float32)), 1); two = np.sort(ds, 1)
        for i in range(len(chunks)):
            others = np.min(np.delete(ds, i, 1), 1)
            for L in isolines(v, F, ds[:, i] - others)[:3]:
                if len(L) > 8 and np.linalg.norm(np.ptp(L, axis=0)) > size * .16: L = L[::max(1, len(L) // 26)]; w, gr = onto(L, 4); P.line(w, 1.05, gr, lift=size * .002, tone=.02 if quiet else 0.)
    for a, nn, w, dep in cracks:
        side = (v - np.asarray(a)) @ unit(nn)
        for L in isolines(v, F, side)[:2]:
            if len(L) > 8 and np.linalg.norm(np.ptp(L, axis=0)) > size * .16:
                L = L[::max(1, len(L) // 30)]; w_, gr = onto(L, 6); faint = quiet or w < .015; P.line(w_, 1.0 if faint else 1.8, gr, lift=size * .002, tone=.02 if faint else 0.)
    # axe-cut strokes: a few parallel dabs hanging from the top edge of a face
    for N, poly, ci in faces:
        area = np.linalg.norm(np.ptp(poly, axis=0)); down = np.array([.25, -1, .1]) - N * (np.array([.25, -1, .1]) @ N)
        if area < size * .22 or np.linalg.norm(down) < .35 or r.uniform() > .95 * cuts: continue
        down = unit(down); side = np.cross(N, down); m = poly.mean(0); s_ = (poly - m) @ side; t_ = (poly - m) @ down; x0 = r.uniform(s_.min() * .7, s_.max() * .15)
        for q in range(r.integers(3, 8)):
            x = x0 + q * size * r.uniform(.022, .040)
            if x > s_.max() * .75: break
            top = t_.min() * r.uniform(.45, .75); ln = size * r.uniform(.06, .17); sk = r.uniform(-.12, .12); pts = np.array([m + side * (x + sk * ln * h + .012 * size * np.sin(h * 3 + q)) + down * (top + ln * h) for h in np.linspace(0, 1, 6)])
            w, gr = onto(pts)
            if np.linalg.norm(w - pts, axis=1).max() < size * .035 and np.linalg.norm(w[-1] - w[0]) > size * .055: P.line(w, r.uniform(.55, 1.0), gr, lift=size * .0015, tone=r.uniform(.03, .35))
    return P

def slab():     # long, two flat faces: cliffs, banks, steps, paving. 3 m
    return rock('slab', [chunk((0, 0, 0), (1.5, .52, .80), 15, 5, [((.03, 1, .02), .40), ((-.02, -1, .03), .40), ((.1, .05, 1), .66)]), chunk((.62, .13, .16), (.82, .42, .60), 11, 9, [((0, 1, -.04), .36)]), chunk((-.98, -.12, -.10), (.60, .40, .70), 11, 14, [((0, -1, 0), .30)])],
        3.0, 5200, 1, cracks=[((-.38, 0, 0), (1, .42, .20), .012, .10)], quiet=True)
def block():    # chunky, blunt: wall stones, footings, boulders. 1.4 m
    return rock('block', [chunk((0, 0, 0), (.66, .52, .56), 17, 23, lo=.80), chunk((.26, -.16, .20), (.42, .34, .38), 10, 31)], 1.4, 3000, 2, k=.022)
def split():    # tall and cracked through: standing stones. 2.6 m
    return rock('split', [chunk((-.10, 0, 0), (.52, 1.28, .56), 15, 41, [((-.35, 1, .1), 1.12)]), chunk((.40, -.26, .06), (.40, .98, .48), 12, 47, [((.55, 1, 0), .80)]), chunk((-.18, -.86, .28), (.46, .42, .44), 10, 52)],
        2.6, 5000, 3, cracks=[((.20, 0, 0), (1, .10, .10), .032, .34), ((-.1, .42, 0), (.18, 1, .25), .012, .06)])
def cluster():  # a few small stones. .9 m
    P = Piece('cluster')
    for i, (x, z, s, sd) in enumerate([(0, 0, .42, 61), (.30, .12, .27, 67), (-.28, .16, .30, 71), (.08, .33, .20, 73), (-.10, -.27, .24, 79), (.42, -.16, .15, 83), (-.46, -.08, .14, 89)]):
        q = rock('s', [chunk((0, 0, 0), (.5, .38, .44), 12, sd, lo=.78)], 1., 620 if s > .25 else 380, sd, k=.03, cuts=.5, lines=.8); P.add(q, (x, s * .20, z), turn('y', i * 57) @ turn('x', 9 * (i % 3) - 9), s)
    return P
def flagstone():
    """old paving: a patch of cut stones with earth in the joints, ground level with the floor, some missing"""
    from shapely.geometry import Polygon, Point; from scipy.spatial import Voronoi
    r = np.random.default_rng(12); g = np.array([(x * .62 + (z % 2) * .31, z * .52) for x in range(-5, 6) for z in range(-4, 5)]) + r.normal(0, .075, (99, 2)); vo = Voronoi(g); P = Piece('flagstone')
    for i, q in enumerate(g):
        R = vo.regions[vo.point_region[i]]; e = np.hypot(q[0] / 1.75, q[1] / 1.15)
        if -1 in R or not R or e > .92 + r.normal(0, .12) or r.uniform() < .12: continue
        c = Polygon(vo.vertices[R]).buffer(-.045).buffer(.02, join_style=1).simplify(.008); c = np.array(c.exterior.coords)[:-1]; n = len(c); V = np.r_[np.c_[c[:, 0], np.full(n, .02), c[:, 1]], np.c_[c[:, 0], np.full(n, -.05), c[:, 1]], [[q[0], .02, q[1]]]]; F = np.array([[2 * n, j, (j + 1) % n] for j in range(n)] + [[j, n + j, (j + 1) % n] for j in range(n)] + [[(j + 1) % n, n + j, n + (j + 1) % n] for j in range(n)]); N = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); F[:n] = F[:n][:, ::-1] if N[:n, 1].mean() < 0 else F[:n]
        P.solid(V, F, np.array([.655, .625, .575]) * r.uniform(.90, 1.06), soft=False, wet=0); o = np.r_[c, c[:1]]; k = r.integers(n)
        for j in range(n): (P.line([(o[j, 0], .021, o[j, 1]), ((o[j, 0] + o[j + 1, 0]) / 2, .021, (o[j, 1] + o[j + 1, 1]) / 2), (o[j + 1, 0], .021, o[j + 1, 1])], r.uniform(.8, 1.3), (0, 1, 0), lift=.002, taper=False) if np.hypot(*(o[j + 1] - o[j])) > .05 else 0)
        if r.uniform() < .35: a_, b_ = c[k], c[(k + n // 2) % n]; t = np.linspace(.03, r.uniform(.5, .97), 6)[:, None]; w_ = a_ + (b_ - a_) * t + r.normal(0, .02, (6, 2)); P.line(np.c_[w_[:, 0], np.full(6, .021), w_[:, 1]], .9, (0, 1, 0), lift=.002)
    return P
TREAD, UNDER = .78, .17        # what you see of a step, and what lies hidden under the next one (keeps the joint closed in a curve)
def stair():
    """a laid step, 2.7 m wide: three dressed stones side by side on a rough one. Flat on top right to its back edge, so no foot and no eye finds a hole."""
    P = Piece('stair'); D = TREAD + UNDER
    for i, (x, w, sd) in enumerate(((-.90, .90, 3), (.03, .92, 8), (.92, .82, 15))):
        q = rock('s', [chunk((0, 0, 0), (w * .56, .30, D * .58), 9, sd, [((0, 1, 0), .19), ((0, -1, 0), .20), ((0, 0, 1), D / 2 + (.0, .012, -.008)[i]), ((0, 0, -1), D / 2), ((1, 0, 0), w * .5 - .006), ((-1, 0, 0), w * .5 - .006), ((0, 1, 1), (.19 + D / 2) / 2 ** .5 - .014)], lo=.97)], 1., 900, sd, k=.010, cuts=.4, lines=1.)
        for a in q.s['paint']: a['c'][:, 3] = 0.
        P.add(q, (x, 0, 0))
    q = rock('s', [chunk((0, 0, 0), (1.36, .20, D * .5), 6, 21, [((0, 1, 0), .10), ((0, -1, 0), .16), ((0, 0, 1), D / 2 - .05), ((0, 0, -1), D / 2 - .02), ((1, 0, 0), 1.30), ((-1, 0, 0), 1.30)], lo=.97)], 2.7, 300, 21, k=.006, cuts=0., lines=0.)      # behind the joints
    for a in q.s['paint']: a['c'][:, 3] = 0.
    P.add(q, (0, .055, 0)); return P
def lighter(p, share=.26):
    """the same rock for a distance: a quarter of the faces, no inner lines"""
    import fast_simplification as fs
    from scipy.spatial import cKDTree
    q = Piece(p.name + '_low')
    for a in p.s['paint']: v, F = fs.simplify(a['v'].astype(np.float32), a['F'].astype(np.int32), target_reduction=1 - share, agg=4); i = cKDTree(a['v']).query(v)[1]; q.solid(v.astype(float), F.astype(int), a['c'][i, :3], wet=a['c'][i, 3])
    return q
def centred(p):
    lo, hi = p.bounds(); m = (lo + hi) / 2
    for L in p.s.values():
        for a in L: a['v'] = a['v'] - m
    return p
if __name__ == '__main__':
    import time; pts = {}
    for f in (slab, block, split, cluster):
        t = time.time(); p = centred(f()); save(Path(__file__).resolve().parent / 'out' / f'{p.name}_low.glb', lighter(p)); pts[p.name] = np.vstack([a['v'][::3] for a in p.s['paint']]); pts[p.name + '_id'] = np.concatenate([np.full(len(a['v'][::3]), i) for i, a in enumerate(p.s['paint'])]); save(Path(__file__).resolve().parent / 'out' / f'{p.name}.glb', p); lo, hi = p.bounds(); print(p.name, p.tris(), np.round(hi - lo, 2), round(time.time() - t, 1), 's')
    for f in (flagstone, stair): p = centred(f()); save(Path(__file__).resolve().parent / 'out' / f'{p.name}.glb', p); print(p.name, p.tris(), np.round(p.bounds()[1], 3))
    import json; t = centred(stair()); v = np.vstack([a['v'] for a in t.s['paint']]); z1 = t.bounds()[1][2]; top = v[(np.abs(v[:, 2]) < .3) & (v[:, 1] > .8 * v[:, 1].max())]; json.dump({'flagstone': float(centred(flagstone()).bounds()[1][1]), 'stair': float(np.median(top[:, 1])), 'stair_back': float(z1 - TREAD / 2)}, open(Path(__file__).parent / 'out/flat.json', 'w'))
    np.savez(Path(__file__).parent / 'out/points.npz', **pts)        # the placing code measures with these
