"""Cutting, folding and lacing clothes for his body, and writing them to the game. Used by every armor in this folder."""
import sys, os, tempfile, importlib
from body import *
import kit
from shapely.geometry import Polygon, Point, LineString, box as sbox
from shapely.ops import unary_union
from scipy.interpolate import CubicSpline
GAME = Path(__file__).resolve().parent.parent.parent / 'game' / 'characters' / 'armor'
STAIN = {}                                     # material -> colour of its second dye, laid on with a sharp brushed edge
SOFT = set()                                   # materials that are cloth: drawn with a dry brush and a woven grain

def start(colours, soft=()):
    """Begin an outfit: its colours, and which of them are cloth."""
    parts.clear(); COL.update(colours); STAIN.clear(); SOFT.clear(); SOFT.update(soft); kit.begin(list(J), onface)

def dye(name=None, fade=.10, dust=.0, dust_top=.55, tint=None):
    """Sun-bleached, uneven colour for the parts named so far (or the last one), and road dust from below."""
    todo = [parts[-1]] if name is None else [p for p in parts if p['name'].startswith(name)]
    for p in todo:
        v = p['v'].astype(float); b = noise(v, 16., 1) + .6 * noise(v, 37., 2); c = np.ones((len(v), 3)) * (1 - fade * ss(.15, .75, b) - fade * .5 * ss(.2, .7, -b))[:, None]
        if dust: c *= 1 - ss(dust_top, .10, v[:, 1])[:, None] * np.array([.6, 1., 1.6]) * dust
        if tint is not None: c *= tint(v)
        p['c'] = c.astype(f32); p['uv'] = (np.stack([np.arctan2(v[:, 0], v[:, 2]) * .17 + .35 * v[:, 0], v[:, 1]], 1) + 2.).astype(f32)

def split_sleeves():
    """The game moves sleeves away from both arms, and body cloth away from arms and scabbard: two rules, so two pieces."""
    A = [idx[a + k] for a in ('upperarm', 'forearm', 'hand') for k in 'LR']; out = []
    for p in parts:
        new = {'soft': 'sleeve', 'cd_': 'sd_'}.get('soft' if p['name'].startswith('soft') else 'cd_' if p['name'].startswith('cd_') else '')
        on = p['W'][:, A].sum(1)[p['F']].mean(1) > .55 if new else np.zeros(len(p['F']), bool)
        for sel, name in ((~on, p['name']), (on, (new or '') + p['name'].replace('cd_', '', 1))):
            if not sel.any(): continue
            u, i = np.unique(p['F'][sel], return_inverse=True); q = dict(p, name=name, F=i.reshape(-1, 3)); q.update({k: p[k][u] for k in ('v', 'n', 'W', 'c', 'uv', 'stain') if k in p}); out.append(q)
    parts[:] = out
def stain(p, wet, wide=.012):
    """Second dye where wet > 0 (metres to the edge). wide = how far the brush may fray."""
    p['stain'] = np.clip(.5 + wet / (2 * wide), 0, 1).astype(f32)
def save(ident):
    """Writes game/characters/armor/<ident>.glb."""
    import export; split_sleeves()
    for p in parts:
        if p['mat'] in STAIN: p['c'] = np.hstack([p['c'][:, :3], p.get('stain', np.zeros(len(p['v']), f32))[:, None]])
    arr = {f'{i}_{q}': p[q] for i, p in enumerate(parts) for q in ('v', 'F', 'n', 'W', 'c', 'uv')}; here = os.getcwd()
    with tempfile.TemporaryDirectory() as t:
        os.chdir(t)
        try:
            np.savez('parts.npz', n=len(parts), **arr); json.dump(dict(parts=[(p['name'], p['mat']) for p in parts], joints=J, colors=COL), open('meta.json', 'w'))
            GAME.mkdir(parents=True, exist_ok=True); export.write(str(GAME / (ident + '.glb')), soft=SOFT, stains=STAIN)
        finally: os.chdir(here)
    print(ident, 'triangles', sum(len(p['F']) for p in parts))

# ---------- cloth cut from the shape of his body ----------
smooth = lambda p: bare(p, 0., False)                       # his body without the lines between the muscles and without feet
def chestline(m):                                             # his trunk alone, for things that go round it
    return trunk(m)
def cloth(name, solid, cut, thick, lo, hi, h, tris, mat, wf=weights, style=None):
    """A cloth of some thickness that follows `solid` (a distance field) wherever cut(p) < 0."""
    def f(p): d = solid(p); return np.maximum(np.maximum(d, -d - thick), cut(p)).astype(f32)
    v, F = mc(f, lo, hi, h, tris); add(name, v, F, mat, wf); return parts[-1]
def hem_weights(top=1.0, low=.80, most=.85, wide=.10):
    """Cloth that hangs below the belt: it follows both thighs softly instead of tearing in the middle."""
    def w(v):
        o = weights(v); y = v[:, 1]; hang = ss(top + .03, top - .03, y) * (np.abs(v[:, 0]) < .30); arms_ = sum(o[k] for k in o if k[:-1] in ('upperarm', 'forearm', 'hand', 'shoulder')); hang = hang * (1 - np.clip(arms_, 0, 1))
        lg = most * ss(top, low, y); sd = ss(-wide, wide, v[:, 0]); n = {k: q * (1 - hang) for k, q in o.items()}
        for k, q in (('hips', 1 - lg), ('thighL', lg * sd), ('thighR', lg * (1 - sd))): n[k] = n.get(k, 0) + hang * q
        return n
    return w
def dashes(name, segs, mat, pj, wf, w=.0016, off=.0020, centre=spine_c):
    """Many short stitches: [((u0, y0), (u1, y1)), ...]"""
    A = np.array([s[0] for s in segs], float); B = np.array([s[1] for s in segs], float); d = B - A; d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9); n = np.stack([-d[:, 1], d[:, 0]], 1) * w / 2
    V = np.stack([A - n, A + n, B - n, B + n], 1).reshape(-1, 2); i = np.arange(len(A))[:, None] * 4; F = np.concatenate([i + [0, 2, 1], i + [1, 2, 3]], 1).reshape(-1, 3); W = pj(V, off); F = orient(V, W, F, centre)
    e = np.linalg.norm(W[F[:, 0]] - W[F[:, 1]], axis=1); f2 = np.linalg.norm(W[F[:, 1]] - W[F[:, 2]], axis=1); F = F[np.maximum(e, f2) < .0125]; add(name, W, F, mat, wf)
def ribbon(name, path, wide, thick, mat, wf, face, seg=26, taper=(1., 1.)):
    """A flat band through 3D points. face(p) = which way its flat side looks."""
    pts = np.array(path, float); t = np.linspace(0, 1, len(pts)); tt = np.linspace(0, 1, seg); c = CubicSpline(t, pts)(tt) if len(pts) > 2 else np.stack([np.interp(tt, t, pts[:, i]) for i in range(3)], 1)
    T = np.gradient(c, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.array([face(q) for q in c], float); N -= T * np.einsum('ij,ij->i', N, T)[:, None]; N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; B = np.cross(T, N)
    k = np.interp(tt, [0, 1], taper)[:, None] * wide / 2; h = thick / 2; ring = np.stack([c - B * k - N * h, c + B * k - N * h, c + B * k + N * h, c - B * k + N * h], 1); V = ring.reshape(-1, 3); F = []
    for i in range(seg - 1):
        for j in range(4): a, b = i * 4 + j, i * 4 + (j + 1) % 4; F += [[a, b, a + 4], [b, b + 4, a + 4]]
    F += [[0, 2, 1], [0, 3, 2]]; e = (seg - 1) * 4; F += [[e, e + 1, e + 2], [e, e + 2, e + 3]]; F = np.array(F); V = V[F].reshape(-1, 3); F = np.arange(len(V)).reshape(-1, 3)      # hard edges
    cc = V[F].mean(1); near = c[np.argmin(((cc[:, None] - c[None]) ** 2).sum(-1), 1)]; bad = np.einsum('ij,ij->i', np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]), cc - near) < 0; F[bad] = F[bad][:, ::-1]
    add(name, V, F, mat, wf)
def belt_weights(v):
    """For what is tied round his waist: the arms never pull at it."""
    o = {k: q for k, q in weights(v).items() if k[:-1] not in ('shoulder', 'upperarm', 'forearm', 'hand')}; t = sum(o.values()); far = t < .05; o['chest'] = o.get('chest', 0) + far * (v[:, 1] > 1.2) * 1.; o['hips'] = o.get('hips', 0) + far * (v[:, 1] <= 1.2) * 1.; t = sum(o.values()); return {k: q / np.maximum(t, 1e-6) for k, q in o.items()}
outward = lambda q: np.array([q[0], 0, q[2]]) / max(np.hypot(q[0], q[2]), 1e-6)
LO = (-.40, 0, -.22); HI = (.40, 1.56, .22)
def ink(name, lines, w, mat, pj, wf, off=.0016, centre=spine_c, longest=.032):
    """Brush strokes [(points, strength)] on any surface; a stroke that falls off an edge is cut there."""
    pen(name, [(p_, w * k) for p_, k in lines], mat, pj, wf, off, centre); p = parts[-1]; v, F = p['v'], p['F']; e = np.maximum.reduce([np.linalg.norm(v[F[:, i]] - v[F[:, j]], axis=1) for i, j in ((0, 1), (1, 2), (2, 0))]); p['F'] = F[e < longest]
def shape(name, geom, mat, pj, wf, off=.0014, g=.008, centre=spine_c, longest=.030):
    """Flat painted shapes (shapely) on a surface."""
    for q in getattr(geom, 'geoms', [geom]):
        if q.geom_type != 'Polygon' or q.area < 4e-6: continue
        patch(name, q, mat, pj, wf, off, g, centre); p = parts[-1]; v, F = p['v'], p['F']; e = np.maximum.reduce([np.linalg.norm(v[F[:, i]] - v[F[:, j]], axis=1) for i, j in ((0, 1), (1, 2), (2, 0))]); p['F'] = F[e < longest]

# ---------- pieces more than one armor uses ----------
def on_limb(side, a, b, f, start=.16):
    """(metres down a limb, angle * .05) -> the surface of f, for drawing on sleeves and legs."""
    a, b = np.array(a, float), np.array(b, float); x = (b - a) / np.linalg.norm(b - a); o = np.array([1., 0, 0]); o -= x * (o @ x); o /= np.linalg.norm(o); z = np.cross(x, o); z *= np.sign(z[2])
    def g(uv, off): an = uv[:, 1] / .05; w = np.outer(np.cos(an), z) + np.outer(np.sin(an), o); return onto(a + np.outer(uv[:, 0], x) + w * start, -w, off, f) * [side, 1, 1]
    return g
def skirt_weights(v):
    """Long cloth below the belt: hips, then thighs, then a little of the shins. The same as his road trousers."""
    return hang(v, .006 + .075 * ss(.60, .86, v[:, 1]))
def tail_weights(v):
    """The same for cloth in one piece behind both legs: it does not tear in the middle."""
    return hang(v, .16)
def hang(v, wd):
    y = v[:, 1]; lg = ss(1.0, .72, y); sd = ss(-1, 1, v[:, 0] / wd); sh = .75 * ss(.66, .40, y); return {'hips': 1 - lg, 'thighL': lg * sd * (1 - sh), 'thighR': lg * (1 - sd) * (1 - sh), 'shinL': lg * sd * sh, 'shinR': lg * (1 - sd) * sh}
def shinwraps(mat, cordmat=None, top=.430, thick=.0080):
    """Strips of cloth wound round the shin, wide enough to count."""
    def f(p): m = mirror(p); y = p[..., 1]; a = np.arctan2(m[..., 0] - .150, m[..., 2] + .004); return leg(m) - thick - .0068 * ((y / .034 - a / (2 * np.pi) + .16 * np.sin(a * 2 + .6) + .5) % 1.) - .004 * ss(.35, .42, y)
    cloth('softshin', f, lambda p: np.maximum(p[..., 1] - top, .084 - p[..., 1]), .008, (-.27, .06, -.14), (.27, top + .02, .13), .0030, 14000, mat)
    if cordmat:
        def c(p): return np.maximum(np.abs(f(p) - .002) - .0032, np.minimum(np.abs(p[..., 1] - top + .028) - .0055, np.abs(p[..., 1] - .125) - .0050)).astype(f32)
        v, F = mc(c, (-.26, .10, -.14), (.26, top, .13), .0028, 4000); add('softcord', v, F, cordmat, weights)
    return f
def baggy(mat, off, low=.36, folds=.0045, tris=20000, seed=0.):
    """Wide trousers caught at the shin. off = [(height, how far from the leg)]."""
    h = PI([q[0] for q in off], [q[1] for q in off])
    def f(p):
        m = mirror(p); y = p[..., 1]; yc = np.clip(y, off[0][0], off[-1][0]); o = h(yc).astype(f32); a = np.arctan2(m[..., 0] - .125, m[..., 2]); d = smin(leg(m), trunk(m) + .002, .05) - o
        return d - folds * (np.sin(a * 5 + 1.3 * np.sin(y * 13 + seed)) * ss(.98, .80, y) * ss(.38, .50, y) + .7 * np.sin(y * 120 + 2.5 * np.sin(a)) * ss(.52, .44, y) * ss(.36, .39, y))
    cloth('softtrousers', f, lambda p: np.maximum(p[..., 1] - 1.05, low - p[..., 1]), .007, (-.30, low - .02, -.20), (.30, 1.07, .20), .0038, tris, mat); return f
def tongue(pts, w0, w1=.0012, pw=1.):
    """A stroke as a shape: starts w0 wide and ends in a point."""
    c = curve(pts); d = np.gradient(c, axis=0); n = np.stack([-d[:, 1], d[:, 0]], 1) / np.linalg.norm(d, axis=1)[:, None]; t = np.linspace(0, 1, len(c)); w = (w1 + (w0 - w1) * (1 - t) ** pw)[:, None] / 2; return Polygon(np.vstack([c + n * w, (c - n * w)[::-1]])).buffer(0)
def curve(pts, n=40): pts = np.array(pts, float); return CubicSpline(np.linspace(0, 1, len(pts)), pts)(np.linspace(0, 1, n)) if len(pts) > 2 else np.linspace(pts[0], pts[1], n)
def thorn(pts, w, peak=.28, barbs=(), n=44):
    """A long thorn: fine, heavy, and out to nothing again. barbs = [(where 0..1, side, length)] grow from it."""
    c = curve(pts, n); d = np.gradient(c, axis=0); L = np.linalg.norm(d, axis=1)[:, None]; tn = d / L; nn = np.stack([-tn[:, 1], tn[:, 0]], 1); t = np.linspace(0, 1, n); pr = np.where(t < peak, (t / peak) ** .75, (1 - (t - peak) / (1 - peak)) ** 1.15); ww = (w * pr + .0010)[:, None] / 2; out = [Polygon(np.vstack([c + nn * ww, (c - nn * ww)[::-1]])).buffer(0)]
    for at, side, ln in barbs: i = int(at * (n - 1)); b = c[i]; s = np.sign(side); e = b + tn[i] * ln * .72 + nn[i] * s * ln * .70; m = b + tn[i] * ln * .55 + nn[i] * s * ln * .22; k = max(w * pr[i] * .9, .003); out.append(Polygon(np.vstack([[b - tn[i] * k * .9], [m], [e], [b + tn[i] * k * 1.1 + nn[i] * s * k * .1]])).buffer(0))
    return unary_union(out)
def loose(width, depth, upper=.066, elbow=.060, cuff=.064, reach=.20, k=.045, back=-.004):
    """The shape of a stiff, loose garment: a plain body and straight sleeves. No muscle shows through it."""
    ys = [q[0] for q in width]; w = PI(ys, [q[1] for q in width]); dd = PI([q[0] for q in depth], [q[1] for q in depth])
    def f(p):
        m = mirror(p); y = np.clip(p[..., 1], ys[0], ys[-1]); d = tube(p, w(y).astype(f32), dd(y).astype(f32), back); d = np.maximum(d, (p[..., 1] - ys[-1]))
        a = smin(smin(cap(m, S + D * .012, S + D * .12, upper - .012, upper), cap(m, S + D * .10, E, upper, elbow), .02), cap(m, E, E + U * reach, elbow, cuff), .02); d = smin(d, a, k); return smin(d, np.minimum(trunk(m), arm(m)) - .0075, .030).astype(f32)          # and never tighter than he is
    def body_(p): y = np.clip(p[..., 1], ys[0], ys[-1]); return tube(p, w(y).astype(f32), dd(y).astype(f32), back)
    f.body = lambda p: smin(body_(p), trunk(mirror(p)) - .0075, .030); return f

# ---------- carving: flat shapes that stand out of a surface ----------
class Flat:
    """A flat drawing as a distance field: < 0 inside. Lets a sign be carved instead of printed."""
    def __init__(self, geom, res=.0005, pad=.016):
        import cv2; from scipy.ndimage import distance_transform_edt as edt
        x0, y0, x1, y1 = geom.bounds; self.o = np.array([x0 - pad, y0 - pad]); self.res = res; w, h = int((x1 - x0 + 2 * pad) / res) + 1, int((y1 - y0 + 2 * pad) / res) + 1; im = np.zeros((h, w), np.uint8); self.box = (x0, y0, x1, y1)
        f = lambda r: np.round((np.array(r.coords) - self.o) / res * 16).astype(np.int32)
        for q in getattr(geom, 'geoms', [geom]):
            if q.geom_type == 'Polygon' and not q.is_empty: one_ = np.zeros_like(im); cv2.fillPoly(one_, [f(q.exterior)] + [f(r) for r in q.interiors], 1, cv2.LINE_8, 4); im |= one_
        self.d = ((edt(im == 0) - edt(im)) * res).astype(f32); self.pad = pad
    def __call__(self, u, y):
        from scipy.ndimage import map_coordinates
        a, b = (np.asarray(y) - self.o[1]) / self.res, (np.asarray(u) - self.o[0]) / self.res; out = np.maximum.reduce([-a, a - self.d.shape[0] + 1, -b, b - self.d.shape[1] + 1]); return map_coordinates(self.d, [a.ravel(), b.ravel()], order=1, mode='nearest').reshape(np.shape(u)) + np.maximum(out, 0).astype(f32) * self.res
def carve(name, geom, mat, where, base, lift, high, lo, hi, h=.0025, tris=20000, wf=weights, ridge=1.1, keep=None):
    """Raises a flat shape out of a surface. where(p) -> its two flat coordinates; base(p) = distance to the surface; it starts `lift` above it and is `high`.
    ridge: how steeply it rises from its edge (chiselled, not cut out with scissors)."""
    F2 = Flat(geom)
    def f(p):
        u, y = where(p); s = F2(u, y); b = base(p) - lift; d = np.maximum.reduce([b - np.minimum(high, .0012 - s * ridge), -b - .0050, s]); return (d if keep is None else np.maximum(d, keep(p))).astype(f32)
    v, F = mc(f, lo, hi, h, tris); add(name, v, F, mat, wf); return parts[-1]
WIDE = lambda x: x * (1 + 2.0 * np.maximum(np.abs(x) - .10, 0))              # follows the curve of his ribs, so a sign keeps its shape where the body turns away
on_back = lambda p: (WIDE(-p[..., 0]) + 9 * (p[..., 2] > -.012), p[..., 1])          # as you see him from behind: right is his right side
on_chest = lambda p: (WIDE(p[..., 0]) + 9 * (p[..., 2] < .012), p[..., 1])
def on_arm(side, mid):
    """(across, metres below the shoulder joint) on the outside of one upper arm. mid = the angle in the middle, 0 = front, 90 degrees = outside."""
    def g(p): q = p * np.array([side, 1, 1], f32) - S.astype(f32); a = np.arctan2(q @ OUT.astype(f32), q[..., 2]) - mid; return a * .068, q @ D.astype(f32)
    return g
def on_forearm(side, mid):
    def g(p): q = p * np.array([side, 1, 1], f32) - E.astype(f32); a = np.arctan2(q @ FO.astype(f32), q[..., 2]) - mid; a = (a + np.pi) % (2 * np.pi) - np.pi; return a * .050, q @ U.astype(f32)
    return g
def on_shin(side, mid=0., r=.052):
    def g(p): m = p * np.array([side, 1, 1], f32); y = p[..., 1]; a = np.arctan2(m[..., 0] - .150 - .05 * (.35 - y), m[..., 2] + .004) - mid; a = (a + np.pi) % (2 * np.pi) - np.pi; return a * r, y
    return g
def strap(name, path, geom, thick, mat, wf, face, wave=0., g=.012):
    """A flat piece of cloth (shape: x across, y = metres along the path) laid along a line through the air, closed on all sides."""
    from shapely import constrained_delaunay_triangles
    pts = np.array(path, float); t = np.linspace(0, 1, len(pts)); q = CubicSpline(t, pts)(np.linspace(0, 1, 160)); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; T = np.gradient(q, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.array([face(o) for o in q], float); N -= T * np.einsum('ij,ij->i', N, T)[:, None]; N /= np.linalg.norm(N, axis=1)[:, None]; B = np.cross(T, N)
    def lay(uv, w): i = np.clip(uv[:, 1], 0, s[-1]); a = lambda M: np.stack([np.interp(i, s, M[:, k]) for k in range(3)], 1); return a(q) + a(B) * uv[:, :1] + a(N) * (w + wave * np.sin(uv[:, 0] * 130 + uv[:, 1] * 9) * np.minimum(uv[:, 1] * 8, 1))[:, None]
    V = []
    x0, y0, x1, y1 = geom.bounds
    for j in range(int(y0 // g), int(y1 // g) + 1):
        for i in range(int(x0 // g), int(x1 // g) + 1):
            c = geom.intersection(sbox(i * g, j * g, (i + 1) * g, (j + 1) * g))
            for r in getattr(c, 'geoms', [c]):
                if r.geom_type != 'Polygon' or r.area < 1e-9: continue
                for t_ in constrained_delaunay_triangles(r).geoms:
                    k = np.array(t_.exterior.coords)[:3]; e1, e2 = k[1] - k[0], k[2] - k[0]; k = k if e1[0] * e2[1] - e1[1] * e2[0] > 0 else k[::-1]; V += [lay(k, np.full(3, thick / 2)), lay(k[::-1], np.full(3, -thick / 2))]
    for r in getattr(geom, 'geoms', [geom]):
        e = np.array(r.exterior.segmentize(g).coords); e = e if r.exterior.is_ccw else e[::-1]
        for a, b in zip(e[:-1], e[1:]): A_, B_ = lay(np.array([a, b]), np.full(2, thick / 2)), lay(np.array([a, b]), np.full(2, -thick / 2)); V += [np.array([A_[0], B_[0], A_[1]]), np.array([A_[1], B_[0], B_[1]])]
    V = np.vstack(V); F = np.arange(len(V)).reshape(-1, 3); mid = np.cross(V[1] - V[0], V[2] - V[0]) @ N[0]
    if mid < 0: F = F[:, ::-1]
    side_ = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); side_ /= np.maximum(np.linalg.norm(side_, axis=1), 1e-12)[:, None]; near = np.argmin(((V[F].mean(1)[:, None] - q[None, ::4]) ** 2).sum(-1), 1) * 4; up_ = np.einsum('ij,ij->i', side_, N[near]); kind = np.where(up_ > .6, 0, np.where(up_ < -.6, 1, 2 + np.arange(len(F))))          # front, back, and every bit of the edge for itself
    key = np.hstack([np.round(V[F].reshape(-1, 3), 5), np.repeat(kind, 3)[:, None]]); _, i, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); add(name, V[F].reshape(-1, 3)[i], inv.reshape(-1, 3), mat, wf); return parts[-1]
def frayed(length, wide, end, seed, tongues=3, narrow=.75):
    """The outline of a long worn strip: narrow where it is tied, torn into uneven tongues at the end."""
    q = np.random.default_rng(seed); y = np.linspace(0, length, 24); w = wide / 2 * np.interp(y / length, [0, .2, 1], [narrow, 1, .92]) * (1 + .05 * np.sin(y * 60 + seed)); L = [(-a, b) for a, b in zip(w, y)]; R = [(a, b) for a, b in zip(w, y)][::-1]; tip = []; e = np.sort(np.r_[-1, q.uniform(-.55, .55, tongues - 1), 1]) * w[-1]
    for i in range(tongues): tip += [((e[i] * .35 + e[i + 1] * .65), length + end * q.uniform(.35, 1.))] + ([(e[i + 1], length - end * q.uniform(.5, 1.6))] if i < tongues - 1 else [])
    return Polygon(L + tip + R).buffer(0)
