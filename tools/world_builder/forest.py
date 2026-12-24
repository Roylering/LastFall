"""The forest: two cedars, a pine, a maple, bamboo, the great cedar, dead trees, and everything that grows or lies on the ground.
Leaves are brush dabs with a clump's round light, held together by ink where a bunch ends."""
from props import *
CEDAR = [rgb('4a5541'), rgb('66734f'), rgb('838d5e'), rgb('98a06c')]; PINE = [rgb('42503f'), rgb('5f7050'), rgb('7f8b5f')]; RUSTL = [rgb('683a2f'), rgb('814b3b'), rgb('93604a'), rgb('a07a58')]; BAMBOOL = [rgb('5b6640'), rgb('7d8650'), rgb('9a9b5f')]
FERN = [rgb('45512f'), rgb('657040'), rgb('858a50')]; DRY = [rgb('7a6a44'), rgb('a08d5c'), rgb('bfab74')]; BARK, PBARK = rgb('877364'), rgb('8f6a56')

# leaf outlines: (along, across) in halves of length and width, first point is the hub of the fan
SHAPE = dict(dab=[(0, 0), (-1, 0), (-.55, .72), (.15, 1), (.70, .62), (1, .10), (.62, -.18), (.80, -.62), (.10, -.92), (-.60, -.62)],
    needle=[(0, 0), (-1, .25), (.1, 1), (1, 0), (.1, -1), (-1, -.25)],
    star=[(-.12, 0), (-1, 0), (-.42, .34), (-.50, 1.0), (.02, .42), (.42, .92), (.30, .24), (1, 0), (.30, -.24), (.42, -.92), (.02, -.42), (-.50, -1.0), (-.42, -.34)],
    frond=[(0, 0), (-1, .12), (-.52, .30), (-.40, .95), (-.12, .34), (.08, .80), (.28, .26), (.52, .52), (.62, .12), (1, 0), (.62, -.12), (.52, -.52), (.28, -.26), (.08, -.80), (-.12, -.34), (-.40, -.95), (-.52, -.30), (-1, -.12)],
    tuft=[(-.9, 0), (-1, .06), (-.35, .72), (-.42, .26), (.30, 1.0), (-.08, .30), (.78, .66), (.12, .12), (1, .0), (.12, -.12), (.78, -.66), (-.08, -.30), (.30, -1.0), (-.42, -.26), (-.35, -.72), (-1, -.06)],
    kite=[(-1, 0), (.05, 1), (1, 0), (.05, -1)],
    blade=[(0, 0), (-1, .8), (0, 1), (1, .0), (0, -1), (-1, -.8)])
FAR = 0      # 1 = the light version from 17 m, 2 = the lightest, a hint of a tree beyond 42 m
def dabs(P, c, d, nrm, L, W, col, rnd, sway=.6, back=1., fold=0., shape='dab', cup=.12):
    """leaves: centre, long direction, which way the flat side looks, length, width, colour, round normal for the light"""
    c, d, nrm, rnd = [np.asarray(q, float).reshape(-1, 3) for q in (c, d, nrm, rnd)]; n = len(c); d = unit(np.broadcast_to(d, (n, 3))); s = unit(np.cross(d, np.broadcast_to(nrm, (n, 3)))); L = np.broadcast_to(L, (n,)); W = np.broadcast_to(W, (n,)); up = np.cross(s, d); full = lambda q: np.broadcast_to(np.asarray(q, float), (n,) + np.shape(q)[1:] if np.ndim(q) > 1 else (n,)); col, rnd, sway = np.broadcast_to(np.asarray(col, float), (n, 3)), np.broadcast_to(rnd, (n, 3)), np.broadcast_to(sway, (n,))
    if FAR == 2: c, d, s, up, L, W, col, rnd, sway = [q[::5] for q in (c, d, s, up, L * 1.9, W * 2.1, col, rnd, sway)]; n = len(c); shape = 'kite'
    if FAR == 1: c, d, s, up, L, W, col, rnd, sway = [q[np.arange(n) % 5 < 4] for q in (c, d, s, up, L * 1.02, W * 1.12, col, rnd, sway)]; n = len(c); shape = 'kite'
    S = np.array(SHAPE[shape]); k = len(S)
    v = c[:, None] + d[:, None] * (S[:, 0] * L[:, None] * .5)[..., None] + s[:, None] * (S[:, 1] * W[:, None] * .5)[..., None] - up[:, None] * ((S[:, 0] ** 2 * cup * L[:, None] + np.abs(S[:, 1]) * fold * W[:, None]))[..., None]
    f = np.array([[0, 1, 2], [0, 2, 3]]) if shape == 'kite' else np.array([[0, i, i + 1 if i + 1 < k else 1] for i in range(1, k)]); F = (np.arange(n)[:, None, None] * k + f[None]).reshape(-1, 3); e = d[:, None] * (S[:, 0] * L[:, None])[..., None] + s[:, None] * (S[:, 1] * W[:, None])[..., None]; e[:, 0] = -d if shape == 'kite' else d
    col = np.broadcast_to(np.asarray(col, float), (n, 3)); a = np.broadcast_to(sway, (n,)); P._put('leaf', v=v.reshape(-1, 3), n=np.repeat(unit(np.broadcast_to(rnd, (n, 3))), k, 0), c=np.c_[np.repeat(col, k, 0), np.repeat(a, k)], uv=np.c_[np.full(k * n, back), np.zeros(k * n)], uv2=octa(unit(e.reshape(-1, 3))), F=F)
def limb(P, pts, rad, color, side=6, wet=.2, r=None):
    """a branch: smooth, tapering, a little crooked"""
    pts = np.asarray(pts, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]; u = np.linspace(0, t[-1], max(8, len(pts) * 3)); q = CubicSpline(t, pts)(u)
    if r is not None: q[1:-1] += r.normal(0, .014 * t[-1] ** .5, (len(q) - 2, 3))
    if FAR and max(rad) < .07: return q
    P.pole(q[::3] if FAR else q, np.interp(u / t[-1], np.linspace(0, 1, len(rad)), rad)[::3 if FAR else 1], color, 4 if FAR else side, wet=wet); return q

def ball_dirs(n, r):
    i = np.arange(n) + .5; ph = np.arccos(1 - 2 * i / n); th = np.pi * (1 + 5 ** .5) * i + r.uniform(0, 6); return unit(np.stack([np.cos(th) * np.sin(ph), np.cos(ph), np.sin(th) * np.sin(ph)], 1) + r.normal(0, .16, (n, 3)))
def tones(pal, k, r):
    k = np.clip(k + r.normal(0, .16, len(k)), 0, .999) * len(pal); return np.array(pal)[k.astype(int)] * (1 + r.normal(0, .05, len(k)))[:, None]
def clump(P, at, rad, n, L, W, pal, r, droop=.5, sway=.6, out=.55, flat=0., low=-1.):
    """one bunch of leaves, light on top and dark below"""
    N = ball_dirs(n, r); N = N[N[:, 1] > low]; rad = np.asarray(rad, float); c = np.asarray(at, float) + N * rad * r.uniform(.72, 1.05, (len(N), 1)); t = unit(np.cross(N, ball_dirs(len(N), r))); d = unit(N * out + t * .7 + np.array([0, -droop, 0])); face = unit(N + r.normal(0, .35, N.shape) + [0, flat, 0]); k = .5 + .42 * N[:, 1] + .12 * (np.linalg.norm((c - at) / rad, axis=1) - .9); dabs(P, c, d, face, L * r.uniform(.7, 1.25, len(N)), W * r.uniform(.75, 1.2, len(N)), tones(pal, k, r), N * [1, .9, 1] + [0, .15, 0], sway)

def trunk(P, pts, rad, color, r, side=12, flare=0., strokes=60, plates=False, moss=1.):
    """a trunk with its bark drawn on. flare = how far the roots spread"""
    if FAR: side = 5 if FAR == 2 else max(6, side // 2 + side // 2 % 2); strokes = 0
    pts = np.asarray(pts, float); t = np.linspace(0, 1, len(pts)); m = (5 if FAR == 2 else 8) if FAR else max(16, len(pts) * 3); u = np.linspace(0, 1, m) ** 1.35; q = CubicSpline(t, pts)(u); R = np.interp(u, np.linspace(0, 1, len(np.atleast_1d(rad))), np.atleast_1d(rad)); T = unit(np.gradient(q, axis=0)); B = unit(np.cross(T, np.where(np.abs(T[:, 1:2]) < .95, [[0, 1., 0]], [[1., 0, 0]]))); 
    for i in range(1, m): B[i] = unit(B[i - 1] - T[i] * (B[i - 1] @ T[i]))
    C = np.cross(T, B); a = np.linspace(0, 2 * np.pi, side, endpoint=False); ph = r.uniform(0, 6); hh = q[:, 1] - q[0, 1]; ribs = flare * np.exp(-np.maximum(hh - .3, 0) / (R[0] * 1.7))[:, None] * np.maximum(np.sin(a * 3 + ph) * .6 + np.sin(a * 5 + ph * 2) * .55, -.1)[None]; wob = 1 + .05 * np.sin(a * 4 + ph)[None] + .035 * (np.arange(side) % 2)[None] + ribs / R[:, None] * R[0]; at = lambda i, aa, w: q[i] + (B[i] * np.cos(aa) + C[i] * np.sin(aa)) * w
    V = (q[:, None] + (R[:, None] * wob)[..., None] * (np.cos(a)[None, :, None] * B[:, None] + np.sin(a)[None, :, None] * C[:, None])); F = []
    for i in range(m - 1):
        for j in range(side): A = i * side + j; D = i * side + (j + 1) % side; F += [[A, A + side, D], [D, A + side, D + side]]
    F = np.array(F); vv = V.reshape(-1, 3); n = normals(vv, F); F = F if np.einsum('ij,ij->i', n, vv - np.repeat(q, side, 0)).mean() > 0 else F[:, ::-1]; b = noise(vv * [1, .25, 1], 5., 2); rib = np.tile(np.arange(side) % 2, m) * .5 + .5 * ss(-.2, .3, b); c = np.asarray(color) * (.84 + .24 * rib)[:, None] * (1 - .18 * ss(1.2, 0, np.repeat(hh, side)))[:, None]; P.solid(vv, F, np.clip(c, 0, 1), wet=moss * np.repeat(ss(5, 1.0, hh) * .8 + .2, side))
    k0 = np.cumsum(np.r_[0, np.linalg.norm(np.diff(q, axis=0), axis=1)]); f = lambda s, aa, j: None
    Rj = R[:, None] * wob
    for _ in range(strokes):
        aa = r.uniform(0, 2 * np.pi); s0 = r.uniform(0, .9) ** 1.3 * k0[-1]; ln = r.uniform(.35, 1.3) * (0.5 if plates else 1.); s = np.linspace(s0, min(s0 + ln, k0[-1]), 6); i = np.interp(s, k0, np.arange(m)); lo = np.floor(i).astype(int).clip(0, m - 2); w = i - lo; g = aa + .10 * np.sin(np.linspace(0, 3, 6) + aa * 3) * (2. if plates else .6); j = (g / (2 * np.pi) * side) % side; j0 = j.astype(int) % side; jw = j - np.floor(j); rr = lambda ii: Rj[ii, j0] * (1 - jw) + Rj[ii, (j0 + 1) % side] * jw
        p = np.stack([(at(lo[x], g[x], rr(lo)[x]) * (1 - w[x]) + at(lo[x] + 1, g[x], rr(lo + 1)[x]) * w[x]) for x in range(6)]); nn = unit(np.stack([B[lo[x]] * np.cos(g[x]) + C[lo[x]] * np.sin(g[x]) for x in range(6)])); None if FAR and r.uniform() < .6 else P.line(p, r.uniform(.7, 1.6), nn, lift=.006, tone=r.uniform(.02, .3)) if r.uniform() < .8 else P.line(p, r.uniform(1.5, 2.4), nn, lift=.006)
        if plates and r.uniform() < .5: x = p[2]; e = unit(np.cross(nn[2], p[-1] - p[0])); P.line([x - e * .06, x + e * .02 + [0, .02, 0], x + e * .09], .9, nn[2], lift=.007, tone=.1)
    return q, R

def cedar(name, seed, H=13., R0=.30, bare=.40, wide=2.1, whorls=17, great=False, broken=False):
    P = Piece(name); r = R_(seed); lean = r.uniform(-.25, .25, 2); tipb = r.uniform(.12, .3) * np.array([np.cos(seed), np.sin(seed)]) * (H / 13); pts = [(0, -.6, 0), (lean[0] * .2, H * .25, lean[1] * .3), (lean[0], H * .55, lean[1]), (lean[0] * .9, H * .86, lean[1] * .8), (lean[0] * .9 + tipb[0], H * (.99 if not broken else .90), lean[1] * .8 + tipb[1])]; q, R = trunk(P, pts, [R0 * 1.15, R0, R0 * .72, R0 * .26, R0 * .05], BARK, r, 22 if great else 12, .95 if great else .38, 420 if great else 120); axis = lambda y: np.array([np.interp(y, q[:, 1], q[:, 0]), y, np.interp(y, q[:, 1], q[:, 2])])
    for y in np.linspace(H * .16, H * bare, 9 if great else 6):       # dead stubs below the crown
        a = r.uniform(0, 6.28); d = np.array([np.cos(a), -.10, np.sin(a)]); w = np.interp(y, q[:, 1], R); P.pole([axis(y) + d * w * .7, axis(y) + d * (w + r.uniform(.15, .6))], [.045, .018], BARK * .85, 5, wet=.2)
    sc = 1.7 if great else 1.
    for i in range(whorls):
        u = ((i + .3) / whorls) ** .92; y = H * (bare + (1 - bare) * u * (.985 if not broken else .86)); reach = wide * (1 - u) ** .88 * r.uniform(.80, 1.14) + (.10 if not broken else .5); k = int(np.interp(u, [0, 1], [7, 3])) + (3 if great else 0)
        for j in range(k):
            a = 2 * np.pi * (j + r.uniform(-.25, .25)) / k + i * 2.4; d = np.array([np.cos(a), 0, np.sin(a)]); L = reach * r.uniform(.72, 1.1); root = axis(y); tip = root + d * L + np.array([0, -.26 * L + .10, 0]); mid = root + d * L * .5 + [0, .06, 0]
            if u < .8: limb(P, [root, mid, tip], [.045 * sc, .03 * sc, .012], BARK * .75, 4, 0)
            for f_, big in ((.92, 1.), (.55, .85)):
                c = root + (tip - root) * f_ + [0, .05, 0]; n = max(4, int((19 if f_ > .8 else 12) * (1.6 if great else 1) * np.interp(u, [.55, 1], [1, .42]))); N = ball_dirs(n, r); e = np.stack([d, [0, 1, 0], np.cross(d, [0, 1., 0])]); o = (N * [.62, .30, .50] * (.55 + .28 * L) * big) @ e; pos = c + o; out = unit(o * [1, .4, 1] + d * .5); dr = unit(d * .75 + out * .5 + np.array([0, -.75, 0]) + r.normal(0, .18, o.shape)); k_ = .50 + .40 * N[:, 1] + .22 * (f_ - .7) + .18 * (u - .4); rn = unit(d * .75 + N * .55 + [0, .55, 0]); dabs(P, pos, dr, unit(out + [0, .9, 0] + r.normal(0, .3, o.shape)), r.uniform(.44, .72, n) * sc ** .7 * np.interp(u, [.6, 1], [1, .7]), r.uniform(.21, .33, n) * sc ** .7 * np.interp(u, [.6, 1], [1, .7]), tones(CEDAR, k_, r), rn, .35 + .5 * u, 1., .10, 'frond', .22)
    if not broken:
        n = 16; f = np.linspace(.90, 1.012, n); c = np.array([axis(H * min(q_, .985)) + [0, H * max(q_ - .985, 0), 0] for q_ in f]); a = np.arange(n) * 2.4; dd = np.stack([np.cos(a) * .55, 0 * a + .9, np.sin(a) * .55], 1); dabs(P, c + dd * [.12, .1, .12], dd, unit(np.stack([np.cos(a), 0 * a + .4, np.sin(a)], 1)), np.linspace(.55, .36, n) * sc ** .5, np.linspace(.24, .14, n) * sc ** .5, tones(CEDAR, np.full(n, .7), r), unit(dd + [0, .3, 0]), .9, 1., .1, 'frond', .1)
    if great:
        y = 2.5; rr = np.interp(y, q[:, 1], R) + .10; a = np.linspace(0, 2 * np.pi, 25); rope(P, np.stack([np.cos(a) * (rr + .02), y + .05 * np.sin(a * 2), np.sin(a) * (rr + .02)], 1) + axis(y) * [1, 0, 1], .13)
        for a in np.arange(.2, 6.2, .75): c, s = np.cos(a), np.sin(a); T_ = Piece('t'); paper(T_, (0, 0, 0), r) if int(a * 4) % 2 else tassel(T_, (0, 0, 0), r); P.add(T_, axis(y) * [1, 0, 1] + np.array([c * (rr + .17), y - .08, s * (rr + .17)]), turn('y', 90 - np.degrees(a)), 1.25)
        for a in np.arange(0, 6.28, .9): roots(P, np.array([np.cos(a) * R0 * .75, .10, np.sin(a) * R0 * .75]), a + r.normal(0, .1), r.uniform(2.4, 4.0), .24, r)
    return P
def roots(P, at, a, L, w, r, color=BARK):
    """a root that snakes over the ground and dives"""
    t = np.linspace(0, 1, 7); b = a + np.cumsum(r.normal(0, .28, 7)); p = np.asarray(at) + np.stack([np.cumsum(np.cos(b)) * L / 7, .07 * np.sin(t * 9 + a) * (1 - t) + np.interp(t, [0, .2, .8, 1], [.14, .05, -.01, -.18]) * (w / .12) ** .5, np.cumsum(np.sin(b)) * L / 7], 1); V = P.pole(p, w * np.interp(t, [0, .5, 1], [1, .7, .3]), color * .95, 7, wet=.9); [P.line(p[1:5] + [0, w * .8, 0] + r.normal(0, w * .25, 3) * [1, 0, 1], .8, (0, 1, 0), lift=.01, tone=.15) for _ in range(2)]
def pine(name, seed, H=7.5, bend=1., lowest=.42):
    P = Piece(name); r = R_(seed); a = r.uniform(0, 6.28); s = np.array([np.cos(a), 0, np.sin(a)]); s2 = np.cross(s, [0, 1., 0]); pts = [np.array([0, -.5, 0]), s * .60 * bend + [0, H * .20, 0], (s * -.25 + s2 * .55) * bend + [0, H * .43, 0], (s * .95 + s2 * .1) * bend + [0, H * .66, 0], s * .30 * bend + [0, H * .82, 0]]; q, R = trunk(P, pts, [.27, .20, .17, .12, .05], PBARK, r, 12, .40, 130, plates=True); m = len(q)
    for i, u in enumerate(np.linspace(lowest, .97, 9)):
        k = int(u * (m - 1)); root = q[k]; b = i * 2.35 + r.uniform(-.3, .3); d = np.array([np.cos(b), 0, np.sin(b)]); L = np.interp(u, [.4, 1], [2.5, .55]) * r.uniform(.8, 1.15); kn = root + d * L * .5 + [0, r.uniform(-.1, .18), 0] + np.cross(d, [0, 1., 0]) * r.uniform(-.3, .3); tip = root + d * L + [0, r.uniform(.0, .3), 0]; limb(P, [root, root + d * L * .22 + [0, -.10, 0] + np.cross(d, [0, 1., 0]) * .12, kn + [0, .10, 0], tip], [R[k] * .55, .075, .055, .03], PBARK * .9, 6, .3, r)
        for c, w in ((tip, 1.), (kn + (tip - kn) * .35 + np.cross(d, [0, 1., 0]) * r.uniform(-.6, .6), .72)):
            w *= np.interp(u, [.4, 1], [1.12, .75]); n = int(105 * w); N = ball_dirs(n, r); N = N[N[:, 1] > -.25]; hub = c + [0, .06, 0]; pos = hub + N * np.array([.86, .26, .86]) * w * r.uniform(.50, 1.0, (len(N), 1)) + [0, .10, 0]
            for q_ in pos[::9]: (P.pole([c, (c + q_) / 2 + [0, -.02, 0], q_], [.016, .010, .005], PBARK * .8, 4, wet=0) if not FAR else 0)
            dd = unit(N * [.75, .25, .75] + [0, .62, 0] + r.normal(0, .22, N.shape)); dabs(P, pos + dd * .06, dd, unit(np.cross(dd, ball_dirs(len(N), r))), r.uniform(.24, .34, len(N)), r.uniform(.24, .36, len(N)), tones(PINE, .46 + .45 * N[:, 1], r), unit(N * [.7, 1, .7] + [0, .5, 0]), .4, .8, .05, 'tuft', .12)
    return P
def maple(name, seed, H=5.8, pal=RUSTL, full=1., tall=False):
    P = Piece(name); r = R_(seed); a = r.uniform(0, 6.28); s = np.array([np.cos(a), 0, np.sin(a)]); q, R = trunk(P, [np.array([0, -.4, 0]), s * .15 + [0, H * .2, 0], s * -.1 + [0, H * (.38 if not tall else .24), 0]], [.19, .15, .13], rgb('6b6057'), r, 10, .3, 26); top = q[-1]
    for i in range(7 if not tall else 9):
        b = i * 2.4 + r.uniform(-.3, .3); d = np.array([np.cos(b), 0, np.sin(b)]); L = r.uniform(1.3, 2.3) * H / 5.2; up = r.uniform(.15, 1.7) * H / 5.2 * (1.45 if i > 4 else 1) if not tall else H * np.interp(i, [0, 8], [.18, .70]) * r.uniform(.92, 1.08); L = L if not tall else L * np.interp(i, [0, 8], [1.05, .45]); kn = top + d * L * .45 + [0, up * .65, 0]; tip = top + d * L * (.55 if i > 4 else 1) + [0, up, 0]; limb(P, [top - [0, .1, 0], kn, tip], [.10, .055, .02], rgb('75695f'), 6, .2, r)
        for c, w in ((tip, 1.), (kn, .7), ((kn + tip) / 2 + np.cross(d, [0, 1., 0]) * r.uniform(-.7, .7), .85)):
            n = int(88 * w * full); N = ball_dirs(n, r); pos = c + N * np.array([.95, .42, .95]) * w * r.uniform(.45, 1.08, (n, 1)); dabs(P, pos, unit(N * [1, .2, 1] + [0, -.55, 0] + r.normal(0, .4, N.shape)), unit([0, 1., 0] + N * .5 + r.normal(0, .35, N.shape)), r.uniform(.17, .27, n), r.uniform(.17, .27, n), tones(pal, .48 + .38 * N[:, 1], r), unit(N + [0, .45, 0]), .8, .8, 0, 'star', .15)
    return P
def bamboo(name, seed, n=13, H=8.5):
    P = Piece(name); r = R_(seed)
    for i in range(n):
        a, d = r.uniform(0, 6.28), r.uniform(.1, 1.25); b = np.array([np.cos(a) * d, 0, np.sin(a) * d]); lean = np.array([np.cos(a), 0, np.sin(a)]) * r.uniform(.2, 1.3); h = H * r.uniform(.72, 1.08); t = np.linspace(0, 1, 9); p = b + np.stack([lean[0] * t ** 2.2, h * t - .3 * t ** 4, lean[2] * t ** 2.2], 1); p[0, 1] = -.3; w = r.uniform(.036, .055); c = rgb('8d9456') * r.uniform(.82, 1.1); k_ = 4 if FAR == 2 else 2 if FAR else 1; P.pole(p[::k_], (w * np.interp(t, [0, .7, 1], [1, .7, .2]))[::k_], c, 3 if FAR else 7, wet=.15)
        for u in np.arange(.05, .85, 9. if FAR else .37 / h * 1.15): c0 = np.array([np.interp(u, t, p[:, k]) for k in range(3)]); an = np.linspace(0, 2 * np.pi, 9); ww = w * np.interp(u, [0, .7, 1], [1, .7, .2]) + .003; P.line(np.stack([np.cos(an) * ww, 0 * an, np.sin(an) * ww], 1) + c0, 1.3, np.stack([np.cos(an), 0 * an, np.sin(an)], 1), taper=False, lift=.002)
        for u in np.linspace(.42, 1., 11):
            c0 = np.array([np.interp(u, t, p[:, k]) for k in range(3)]); an = r.uniform(0, 6.28); dd = np.array([np.cos(an), .15, np.sin(an)]); L = r.uniform(.45, 1.0) * np.interp(u, [.4, .7, 1], [.7, 1, .5]); P.pole([c0, c0 + dd * L], [.010, .004], c * .9, 4, wet=0) if not FAR else 0; m = 9; f = r.uniform(.35, 1.05, m); pos = c0 + dd * L * f[:, None] + r.normal(0, .07, (m, 3)); dabs(P, pos, unit(dd * .7 + r.normal(0, .35, (m, 3)) + [0, -.75, 0]), unit(r.normal(0, .5, (m, 3)) + [0, .8, 0]), r.uniform(.28, .46, m), r.uniform(.05, .08, m), tones(BAMBOOL, np.full(m, .35 + .4 * u), r), unit(dd + [0, .7, 0]) + r.normal(0, .2, (m, 3)), 1., .45, .15, 'needle', .2)
    return P
def dead(name, seed, H=6.5):
    P = Piece(name); r = R_(seed); s = r.normal(0, .5, 3) * [1, 0, 1]; C = rgb('6a625a'); q, R = trunk(P, [(0, -.5, 0), s * .6 + [0, H * .3, 0], s * -.4 + [0, H * .62, 0], s * .8 + [0, H, 0]], [.27, .20, .13, .03], C, r, 12, .55, 110); m = len(q)
    for i, u in enumerate(np.linspace(.42, .92, 8)):
        k = int(u * (m - 1)); b = i * 2.4 + r.uniform(-.4, .4); d = np.array([np.cos(b), 0, np.sin(b)]); L = np.interp(u, [.4, 1], [2.2, .7]) * r.uniform(.6, 1.2); p1 = q[k] + d * L * .45 + [0, r.uniform(.1, .5), 0]; p2 = p1 + d * L * .5 + [0, r.uniform(-.1, .7), 0] + np.cross(d, [0, 1., 0]) * r.uniform(-.5, .5); limb(P, [q[k], p1, p2], [R[k] * .6, .05, .012], C * .95, 6, .2, r)
        for _ in range(2): e = p1 + (p2 - p1) * r.uniform(.1, .7); g_ = r.normal(0, .3, 3); limb(P, [e, e + g_ + [0, .25, 0], e + g_ * 1.9 + [0, .62, 0]], [.026, .016, .004], C * .9, 5, 0)
    return P
# ---------- low growth
def fern(name, seed, n=10):
    P = Piece(name); r = R_(seed)
    for i in range(n):
        a = i * 2.4 + r.uniform(-.2, .2); d = np.array([np.cos(a), 0, np.sin(a)]); L = r.uniform(.55, .85); hi = r.uniform(.30, .52); t = np.linspace(0, 1, 22); p = np.stack([d[0] * L * t, hi * np.sin(t * 2.35) * 1.15, d[2] * L * t], 1); P.pole(p[::4], np.linspace(.010, .002, len(p[::4])), FERN[0] * .9, 4, wet=0); s = np.cross(d, [0, 1., 0]); w = .20 * np.sin(np.pi * np.clip(t * .92 + .10, 0, 1)) ** .8; T = unit(np.gradient(p, axis=0))
        for sg in (1, -1): c = p + s * sg * w[:, None] * .5; dabs(P, c, s * sg + T * .45 + [0, -.18, 0], np.cross(T, s * sg) * sg + [0, .6, 0], w * 1.12 + .02, .046, tones(FERN, .35 + .5 * t, r), unit(d * .35 + [0, 1, 0] + s * sg * .3), .6, .12, .1, 'kite', .15)
    return P
def grass(name, seed, n=34, H=.42, pal=DRY, spread=.22):
    P = Piece(name); r = R_(seed); a = r.uniform(0, 6.28, n); d = np.stack([np.cos(a), 0 * a, np.sin(a)], 1); rad = r.uniform(0, spread, n); h = H * r.uniform(.55, 1.15, n); base = d * rad[:, None]; bend = r.uniform(.15, .75, n)
    for k, (f0, f1, w) in enumerate(((0, .55, 1.), (.45, 1., .85))): p = lambda f: base + d * (bend * h * f ** 2)[:, None] + np.array([0, 1, 0]) * (h * (f - .22 * bend * f ** 3))[:, None]; A, B_ = p(f0), p(f1); dabs(P, (A + B_) / 2 - [0, .03 * (k == 0), 0], B_ - A, d + [0, .4, 0], np.linalg.norm(B_ - A, axis=1) * 1.12, .030 * w * (H / .42) ** .5, tones(pal, np.full(n, .25 + .4 * k), r), unit(d * .3 + [0, 1, 0]), .3 + .8 * k, .08, 0, 'needle' if k else 'blade', .05)
    return P
def pampas(name, seed):
    """autumn silver grass with its pale plumes"""
    P = grass(name, seed, 46, .95, [rgb('6e6a44'), rgb('918a5a'), rgb('b0a470')], .20); r = R_(seed + 1)
    for i in range(9): a = r.uniform(0, 6.28); d = np.array([np.cos(a), 0, np.sin(a)]); h = r.uniform(1.25, 1.75); b = r.uniform(.15, .45); t = np.linspace(0, 1, 6); p = np.stack([d[0] * b * t ** 2, h * t, d[2] * b * t ** 2], 1); P.pole(p, .007, DRY[1], 4, wet=0); m = 13; f = np.linspace(.78, 1.10, m); c = np.array([d[0], 0, d[2]]) * (b * f ** 2)[:, None] + np.array([0, 1, 0]) * (h * f - .12 * np.maximum(f - .95, 0) * 6)[:, None]; dabs(P, c + r.normal(0, .02, (m, 3)), unit(d * .8 + [0, .35, 0] + r.normal(0, .35, (m, 3))), r.normal(0, 1, (m, 3)), r.uniform(.13, .20, m), .035, tones([rgb('b7a98a'), rgb('cfc3a4'), rgb('ddd3b8')], np.full(m, .6), r), unit(d + [0, 1, 0]), 1.3, .12)
    return P
def bush(name, seed, pal=FERN, R=.62):
    P = Piece(name); r = R_(seed); [clump(P, (x * R, y * R, z * R), np.array([.72, .58, .72]) * R * s, int(190 * s), .17, .11, pal, r, .1, .5, .8, .2, -.55) for x, y, z, s in ((0, .55, 0, 1.), (.62, .38, .2, .8), (-.55, .36, .3, .82), (.05, .34, -.6, .8))]; [P.pole([(0, -.1, 0), (np.cos(a) * R * .4, R * .5, np.sin(a) * R * .4)], [.022, .012], BARK, 5, wet=0) for a in (0, 2, 4)]; return P
def litter(name, seed, pal, n=120, R=1.0):
    """fallen leaves"""
    P = Piece(name); r = R_(seed); cx = r.normal(0, .55, (5, 2)) * R; w_ = r.dirichlet(np.ones(5) * 1.2); k_ = r.choice(5, n, p=w_); e_ = cx[k_] + r.normal(0, .34, (n, 2)) * R * [1.3, .8]; c = np.stack([e_[:, 0], np.full(n, .018) + r.uniform(0, .02, n), e_[:, 1]], 1); g = r.uniform(0, 6.28, n); dabs(P, c, np.stack([np.cos(g), r.normal(0, .12, n), np.sin(g)], 1), [0, 1, 0] + r.normal(0, .18, (n, 3)), r.uniform(.055, .10, n), r.uniform(.05, .09, n), tones(pal, r.uniform(.1, .9, n), r), np.tile([0, 1., 0], (n, 1)), 0., .02, 0, 'star' if pal is RUSTL else 'dab', -.08); return P
def log():
    P = Piece('log'); r = R_(41); q, R = trunk(P, [(-2.3, .24, 0), (-.7, .27, .10), (1.0, .25, -.05), (2.2, .22, .1)], [.30, .27, .24, .20], BARK * .92, r, 12, 0, 46); 
    for x, s, w in ((-2.3, -1, .29), (2.2, 1, .19)):
        c = np.array([x + s * .01, .24 if s < 0 else .22, 0 if s < 0 else .1]); lathe(P, c, [(0, .01), (w * .5, .012), (w * .98, .0)], rgb('a38a66'), 12, turn('z', -90 * s), wet=.1); [P.line(np.stack([0 * a_ + s * .02, np.cos(a_) * w * f, np.sin(a_) * w * f], 1) + c, .8, (s, 0, 0), taper=False, tone=.2) for f in (.35, .65) for a_ in [np.linspace(0, 6.28, 17)]]
    for x, a in ((-1.2, 1.), (.4, 2.2)): P.pole([(x, .4, 0), (x + .1, .75, np.cos(a) * .3)], [.06, .03], BARK * .85, 6)
    return P
def stump():
    P = Piece('stump'); r = R_(42); a = np.linspace(0, 6.28, 15)[:-1]; trunk(P, [(0, -.3, 0), (0, .15, 0), (.02, .52, 0)], [.40, .36, .34], BARK, r, 14, .30, 26); lathe(P, (.02, .50, 0), [(0, .035), (.18, .03), (.345, .01)], rgb('a8906b'), 14, wet=.6); [P.line(np.stack([np.cos(b) * f + .02, 0 * b + .545, np.sin(b) * f], 1), .8, (0, 1, 0), taper=False, tone=.15) for f in (.08, .16, .25) for b in [np.linspace(0, 6.28, 19)]]; [roots(P, np.array([np.cos(b) * .36, .0, np.sin(b) * .36]), b, r.uniform(.6, 1.1), .09, r) for b in (0, 1.4, 2.7, 4.2, 5.3)]; return P
def rootset(name, seed): P = Piece(name); r = R_(seed); [roots(P, (r.normal(0, .15), 0, r.normal(0, .3)), .2 + r.normal(0, .35) + (np.pi if i % 2 else 0), r.uniform(1.0, 1.9), r.uniform(.05, .085), r) for i in range(5)]; return P
def radish():      # a vegetable row, 2 m
    P = Piece('radish'); r = R_(44); P.solid(*mc(lambda p: ell(p, (0, -.06, 0), (1.12, .20, .26)) * .5 + .012 * noise(p, 14.), (-1.2, -.1, -.35), (1.2, .22, .35), .05, 500), rgb('7d6748'), wet=0)
    for x in np.linspace(-.9, .9, 7): lathe(P, (x, .08, 0), [(0, 0), (.035, 0), (.03, .06), (0, .07)], rgb('d2cbb4'), 8, wet=0); m = 9; a = np.arange(m) * 2.4; d = np.stack([np.cos(a), 0 * a + .9, np.sin(a)], 1); dabs(P, np.array([x, .14, 0]) + d * .10, d, np.stack([np.cos(a), 0 * a + 1.4, np.sin(a)], 1), r.uniform(.20, .30, m), .075, tones(FERN, r.uniform(.4, .95, m), r), unit(d + [0, .5, 0]), .4, .05)
    return P
FOREST = dict(cedar_a=lambda: cedar('cedar_a', 3), cedar_b=lambda: cedar('cedar_b', 8, 10.5, .24, .30, 1.9, 15), cedar_c=lambda: cedar('cedar_c', 19, 15.5, .36, .48, 2.3, 16), cedar_d=lambda: cedar('cedar_d', 27, 11.5, .33, .44, 2.0, 12, broken=True), pine_a=lambda: pine('pine_a', 5), pine_b=lambda: pine('pine_b', 16, 9.2, .30, .50), maple_a=lambda: maple('maple_a', 7), maple_b=lambda: maple('maple_b', 18, 7.4, tall=True), bamboo_a=lambda: bamboo('bamboo_a', 9), great_cedar=lambda: cedar('great_cedar', 12, 23., .95, .30, 5.2, 24, True), dead_a=lambda: dead('dead_a', 14), dead_b=lambda: dead('dead_b', 23, 4.6),
    fern_a=lambda: fern('fern_a', 1), fern_b=lambda: fern('fern_b', 6, 7), grass_dry=lambda: grass('grass_dry', 2), grass_green=lambda: grass('grass_green', 4, 30, .32, FERN), pampas=lambda: pampas('pampas', 5), bush_a=lambda: bush('bush_a', 3), bush_b=lambda: bush('bush_b', 8, [rgb('5d3a2a'), rgb('7d5638'), rgb('937147')], .5),
    leaves_red=lambda: litter('leaves_red', 3, RUSTL), leaves_brown=lambda: litter('leaves_brown', 7, [rgb('5f4a33'), rgb('7f6340'), rgb('9c7d4e')]), log=log, stump=stump, roots_a=lambda: rootset('roots_a', 3), roots_b=lambda: rootset('roots_b', 9), radish=radish)
if __name__ == '__main__':
    for n, f in FOREST.items():
        if len(sys.argv) > 1 and n not in sys.argv[1:]: continue
        FAR = 0; p = f(); save(Path(__file__).parent / f'out/{n}.glb', p); lo, hi = p.bounds(); t = p.tris(); more = ''
        if hi[1] > 3:
            for FAR, tag in ((1, '_far'), (2, '_dot')):
                q = f(); q.name = n + tag
                if FAR == 2:             # one single surface: the trunk is drawn with the leaves
                    q.s.pop('stroke', None)
                    for a in q.s.pop('paint', []): q.s.setdefault('leaf', []).append(dict(v=a['v'], n=a['n'], c=np.c_[a['c'][:, :3], np.zeros(len(a['v']))], uv=np.zeros((len(a['v']), 2)), uv2=a['uv2'], F=a['F']))
                save(Path(__file__).parent / f'out/{n}{tag}.glb', q); more += f' {tag} {q.tris()}'
        print(n, t, more, lo.round(1), hi.round(1))
