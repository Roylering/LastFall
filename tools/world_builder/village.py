"""The village: a thatched farmhouse and a board-roofed house, each built from rules so that no two copies are the same, and everything that stands around them.
Every house faces +z (south). y = 0 is the ground, posts and walls go on below it so uneven ground never leaves a gap."""
import numpy as np
from wkit import *
from rocks import rock, chunk, centred
WOOD, GREY, DARK = rgb('6e5b49'), rgb('91867a'), rgb('342c26'); PLASTER, CLAY, PAPER = rgb('c4b08a'), rgb('8d6f4d'), rgb('ddd2b5'); THATCH, STRAW, BAMBOO = rgb('8b7d62'), rgb('ab9b74'), rgb('9c9463'); ROPE = rgb('b3a079')
_stones = None
def stones():
    """small footing stones, cut the same way as the four master rocks"""
    global _stones
    if _stones is None: _stones = [centred(rock('s', [chunk((0, 0, 0), (.5, .36, .46), 12, s, lo=.8)], 1., 260, s, k=.035, cuts=.0, lines=.55)) for s in (5, 17, 29)]
    return _stones
def stone(P, at, w, h, r):
    s = stones()[r.integers(3)]; P.add(s, at, turn('y', r.uniform(0, 360)) @ np.diag([w, h / .72, w * r.uniform(.8, 1.1)]))

def sheet(P, o, u, v, n, nu, nv, color, wet=.6, skip=None):
    """a wall surface with room for stains. o = corner, u and v = its two sides, color = function(s, t, point) or one colour"""
    o, u, v, n = [np.asarray(a, float) for a in (o, u, v, n)]; S, T = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1), indexing='ij'); p = o + S[..., None] * u + T[..., None] * v; got = color(S, T, p) if callable(color) else np.broadcast_to(color, p.shape); c, m, what = got if isinstance(got, tuple) else (got, None, 0)
    I = np.arange(S.size).reshape(S.shape); a, b, c_, d = I[:-1, :-1].ravel(), I[1:, :-1].ravel(), I[1:, 1:].ravel(), I[:-1, 1:].ravel(); F = np.r_[np.c_[a, b, c_], np.c_[a, c_, d]]
    if np.dot(np.cross(u, v), n) < 0: F = F[:, ::-1]
    P.solid(p.reshape(-1, 3), F, np.clip(np.asarray(c).reshape(-1, 3), 0, 1), soft=True, wet=wet, ink=np.broadcast_to(n, (S.size, 3)), stain=None if m is None else m.reshape(-1), what=what)

def grain(P, a, b, w, n, r, count=2, tone=.25):
    """wood grain: long uneven strokes on the face of a timber that looks along n"""
    a, b, n = [np.asarray(q, float) for q in (a, b, n)]; d = b - a; L = np.linalg.norm(d); s = np.cross(n, d / L)
    for i in range(count):
        u0 = r.uniform(0, .5); u1 = u0 + r.uniform(.25, .5); o = r.uniform(-.32, .32) * w; q = np.linspace(u0, min(u1, .98), 6); P.line(a + d * q[:, None] + s * (o + .03 * w * np.sin(q * 17 + i))[:, None], r.uniform(.45, .8), n, lift=.003, tone=tone * r.uniform(.5, 1.5))

def clay_wall(r, old=.5):
    seed = r.uniform(0, 50); base = PLASTER * (1 + r.normal(0, .04))
    def f(S, T, p):
        q = noise(p + seed, 1.9) * .6 + noise(p + seed, 5.1) * .4; c = base * (1 + .05 * q)[..., None]; damp = ss(.42, .0, T + .16 * q); c = c * (1 - .30 * damp)[..., None]; return c, np.clip(.5 + (q * .8 + .35 * old + .30 * ss(.5, 0, T) - .56) * 1.6, 0, 1), 2
    return f

MARKS = dict(river=[[(-.5, .5), (-.55, .0), (-.72, -.5)], [(0, .42), (0, -.38)], [(.55, .5), (.55, -.52)]], hill=[[(-.75, -.4), (0, .5), (.75, -.4)], [(-.35, -.42), (.35, -.42)]])
class House:
    def __init__(self, name, seed): self.P = Piece(name); self.r = np.random.default_rng(seed); self.wood = WOOD * self.r.uniform(.88, 1.12)
    def post(self, x, z, y1, w=.15, y0=-.7, foot=True):
        P, r = self.P, self.r; P.box((x, (y0 + y1) / 2, z), (w, y1 - y0, w), self.wood, rough=.005, seed=int(r.integers(1e6)))
        for n in ((0, 0, 1), (0, 0, -1), (1, 0, 0), (-1, 0, 0)): grain(P, np.array([x, .35, z]) + np.array(n) * w / 2, np.array([x, y1, z]) + np.array(n) * w / 2, w, n, r, 1)
        if foot: stone(P, (x, -.13, z), .44, .52, r)
    def bay(self, a, b, kind, y0=.45, y1=2.18):
        """one stretch of wall between two posts, a to b (x, z). The outside is on the right-hand side when walking from a to b."""
        P, r = self.P, self.r; a, b = np.array([a[0], 0, a[1]]), np.array([b[0], 0, b[1]]); d = b - a; L = np.linalg.norm(d); d = d / L; n = np.array([-d[2], 0, d[0]]) * 1.; up = np.array([0, 1., 0]); at = lambda s, y, o=0.: a + d * s + up * y + n * o
        if kind != 'none':      # under the floor: dark, closed off, reaching into the ground
            sheet(P, at(0, -.7, -.10), d * L, up * (y0 + .7), n, 2, 2, DARK * .9, wet=0); P.beam(at(0, y0 - .05, .0), at(L, y0 - .05, .0), .13, .13, self.wood, seed=int(r.integers(1e6)))
        if kind in ('plaster', 'half', 'window'):
            low = y0 + (.75 if kind == 'half' else 0); sheet(P, at(.06, low, .0), d * (L - .12), up * (y1 - low), n, max(4, int(L / .16)), 12, clay_wall(r, r.uniform(.2, .9)), wet=.35)
            if kind == 'half':
                k = int((L - .1) / .17)
                for i in range(k): P.box(at((i + .5) * L / k, y0 + .37, .02), (L / k * .94 if abs(d[0]) > .5 else .03, .76, .03 if abs(d[0]) > .5 else L / k * .94), GREY * r.uniform(.72, 1.02), rough=.003, seed=i + int(r.integers(1e5)))
                P.beam(at(0, low, .03), at(L, low, .03), .05, .06, self.wood)
            if kind == 'window' or (kind == 'plaster' and L > 1.5): P.beam(at(0, 1.55 if kind == 'window' else 1.32, .015), at(L, 1.55 if kind == 'window' else 1.32, .015), .05, .09, self.wood)
            if kind == 'window':
                w = min(L * .55, 1.1); s0 = (L - w) / 2; sheet(P, at(s0, .98, .012), d * w, up * .55, n, 1, 1, DARK, wet=0); P.beam(at(s0 - .05, .98, .03), at(s0 + w + .05, .98, .03), .07, .06, self.wood)
                for i in range(9): P.beam(at(s0 + w * i / 8, .98, .035), at(s0 + w * i / 8, 1.53, .035), .035, .035, self.wood * 1.1)
        elif kind == 'shoji':
            k = max(2, int(round(L / .92))); w = L / k
            for i in range(k):
                o = .03 if i % 2 else -.015; s = i * w; sheet(P, at(s + .03, y0 + .32, o), d * (w - .06), up * (y1 - y0 - .38), n, 3, 4, lambda S, T, p: PAPER * (1 + .05 * noise(p, 3.7) - .13 * ss(.25, 0, T) - .06 * ss(.5, 1, np.abs(S * 2 - 1)))[..., None], wet=0); P.box(at(s + w / 2, y0 + .16, o), (w * .96 if abs(d[0]) > .5 else .025, .30, .025 if abs(d[0]) > .5 else w * .96), self.wood * 1.15)
                for q in (0.02, .98): P.beam(at(s + w * q, y0, o + .01), at(s + w * q, y1, o + .01), .035, .035, self.wood * 1.1)
                for q in (1, 2): P.line([at(s + w * q / 3, y0 + .33, o + .006), at(s + w * q / 3, y1 - .06, o + .006)], 1.0, n, taper=False, tone=.02 * 0)
                for q in range(1, 6): y = y0 + .32 + (y1 - y0 - .38) * q / 6; P.line([at(s + .04, y, o + .006), at(s + w - .04, y, o + .006)], .85, n, taper=False)
                P.beam(at(s, y0 + .32, o + .01), at(s + w, y0 + .32, o + .01), .03, .04, self.wood * 1.1)
        elif kind in ('boards', 'shut'):
            k = max(2, int(L / (.19 if kind == 'boards' else .30)))
            for i in range(k): w = L / k; P.box(at((i + .5) * w, (y0 + y1) / 2, .0), (w * .95 if abs(d[0]) > .5 else .035, y1 - y0, .035 if abs(d[0]) > .5 else w * .95), GREY * r.uniform(.68, 1.0), rough=.004, seed=i + int(r.integers(1e5))); grain(P, at((i + .5) * w, y0, .02), at((i + .5) * w, y1, .02), w, n, r, 1)
            for y in ((.80, 1.75) if kind == 'boards' else (.75, 1.3, 1.85)): P.beam(at(0, y, .035), at(L, y, .035), .03, .06, self.wood)
        elif kind == 'door':     # an open doorway: earth floor, dark inside, half a door slid back, a cloth above
            sheet(P, at(0, -.7, -1.3), d * L, up * (y1 + .7), n, 2, 2, DARK * .75, wet=0); sheet(P, at(0, .10, -1.3), d * L, n * 1.35, up, 2, 2, CLAY * .55, wet=0)
            for s, o in ((0, 1), (L, -1)): sheet(P, at(s, -.7, -1.3), n * 1.3, up * (y1 + .7), d * o, 1, 2, DARK * .9, wet=0)
            w = L * .46
            for i in range(4): P.box(at((i + .5) * w / 4, 1.12, -.05), (w / 4 * .95 if abs(d[0]) > .5 else .03, 2.0, .03 if abs(d[0]) > .5 else w / 4 * .95), GREY * r.uniform(.75, 1.0), rough=.003, seed=i)
            for y in (.5, 1.2, 1.9): P.beam(at(0, y, -.02), at(w, y, -.02), .03, .06, self.wood)
        elif kind == 'open': sheet(P, at(0, y0, -1.6), d * L, up * (y1 - y0), n, 2, 2, DARK * .8, wet=0)
    def cloth(self, a, b, y, h, color, slits=3, mark=None):
        """a door cloth: hangs from a pole, split into strips, a little wind in it"""
        P, r = self.P, self.r; a, b = np.array([a[0], y, a[1]]), np.array([b[0], y, b[1]]); d = b - a; L = np.linalg.norm(d); d /= L; n = np.array([-d[2], 0, d[0]]); P.pole([a - d * .12, b + d * .12], .02, BAMBOO, 6)
        for i in range(slits):
            s = np.linspace(i / slits + .008, (i + 1) / slits - .008, 6); t = np.linspace(0, 1, 7); S, T = np.meshgrid(s, t, indexing='ij'); ph = r.uniform(0, 6); H = h * (1 + r.uniform(-.06, .03)); o = .02 + (.05 * np.sin(S * L * 7 + ph) + .05) * T; p = a + (S * L)[..., None] * d + o[..., None] * n - (T * H)[..., None] * np.array([0, 1, 0]); c = color * (1 + .10 * noise(p, 6., i) - .16 * T)[..., None]; I = np.arange(S.size).reshape(S.shape); A, B, C, D = I[:-1, :-1].ravel(), I[1:, :-1].ravel(), I[1:, 1:].ravel(), I[:-1, 1:].ravel(); F = np.r_[np.c_[A, D, C], np.c_[A, C, B]]; v = p.reshape(-1, 3)
            v2 = np.vstack([v, v - n * .008]); F2 = np.vstack([F, F[:, ::-1] + len(v)]); P.solid(v2, F2, np.clip(np.vstack([c.reshape(-1, 3)] * 2), 0, 1), ink=np.vstack([np.broadcast_to(n, v.shape), np.broadcast_to(-n, v.shape)]) + .6 * np.vstack([(np.c_[S.reshape(-1) * 0]) + np.outer(np.sign(S.reshape(-1) - s.mean()) * (np.abs(S.reshape(-1) - s.mean()) > .49 * np.ptp(s)), d)] * 2), wet=0)
            for line in MARKS.get(mark, []):      # the sign painted on it, running across the strips
                q = np.array(line, float); u = np.linspace(0, 1, 40); X = L / 2 + np.interp(u, np.linspace(0, 1, len(q)), q[:, 0]) * h * .5; Y = -h * .46 + np.interp(u, np.linspace(0, 1, len(q)), q[:, 1]) * h * .5; run = []
                for x_, y_ in list(zip(X, Y)) + [(1e9, 0)]:
                    if s[0] * L <= x_ <= s[-1] * L: run.append(a + d * x_ + n * (.02 + (.05 * np.sin(x_ * 7 + ph) + .05) * (-y_ / H) + .006) + np.array([0, y_, 0]))
                    else:
                        if len(run) > 2: P.solid(*ribbon(run, n, .035), PAPER * .92, wet=0)
                        run = []
    def step(self, x, z, w=.9, h=.26): stone(self.P, (x, h * .28, z), w, h * 1.6, self.r)
    def veranda(self, x0, x1, z, depth=.95, y=.45):
        P, r = self.P, self.r; k = int(depth / .16)
        for i in range(k): P.box(((x0 + x1) / 2 + r.uniform(-.02, .02), y - .025, z + (i + .5) * depth / k), (x1 - x0 + r.uniform(-.03, .03), .045, depth / k * .95), GREY * r.uniform(.82, 1.05), rough=.003, seed=i + 40); grain(P, (x0, y, z + (i + .5) * depth / k), (x1, y, z + (i + .5) * depth / k), .15, (0, 1, 0), r, 2)
        P.beam((x0, y - .10, z + depth - .06), (x1, y - .10, z + depth - .06), .10, .11, self.wood); n = max(2, int((x1 - x0) / 1.7) + 1); sheet(P, (x0, -.7, z + .02), (x1 - x0, 0, 0), (0, y + .6, 0), (0, 0, 1), 2, 1, DARK, wet=0)
        for x in np.linspace(x0 + .08, x1 - .08, n): P.box((x, (y - .15 - .6) / 2, z + depth - .08), (.10, y + .45, .10), self.wood); stone(P, (x, -.13, z + depth - .08), .36, .46, r)

def ribbon(pts, n, w):
    pts = np.asarray(pts, float); T = np.gradient(pts, axis=0); S = unit(np.cross(n, T)) * w / 2; V = np.empty((2 * len(pts), 3)); V[::2] = pts + S; V[1::2] = pts - S; F = []
    for i in range(len(pts) - 1): A = 2 * i; F += [[A, A + 2, A + 1], [A + 1, A + 2, A + 3]]
    F = np.array(F); a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]
    if (np.cross(b - a, c - a) @ n).sum() < 0: F = F[:, ::-1]
    return V, F

def thatch(H, x0, x1, z0, z1, eave, pitch, over=.95, thick=.42, seed=0, gable=0., straw=THATCH, old=rgb('6d6656'), wear=.7, patches=0):
    """a hipped thatched roof: steep, thick, cut square at the eaves, laid in courses. gable > 0 makes the short ends steeper."""
    P, r = H.P, H.r; X0, X1, Z0, Z1 = x0 - over, x1 + over, z0 - over, z1 + over; cx, cz = (X0 + X1) / 2, (Z0 + Z1) / 2; hx, hz = (X1 - X0) / 2, (Z1 - Z0) / 2; t = np.tan(np.radians(pitch)); te = np.tan(np.radians(pitch + gable)); cs, ce = np.cos(np.radians(pitch)), np.cos(np.radians(pitch + gable)); top = eave + hz * t
    def f(p, solid=True):
        x, y, z = np.abs(p[..., 0] - cx), p[..., 1], np.abs(p[..., 2] - cz); y = y + .10 * (x / hx) ** 2 * 0 + .05 * np.sin(p[..., 0] * .9 + seed) ; a = (y - eave - (hz - z) * t) * cs; b = (y - eave - (hx - x) * te) * ce; o = smax(a, b, .32); run = np.maximum(hz - z, 0) / cs; saw = (run / .62 + .12 * noise(p, 1.3, 2)) % 1.
        o = o - thick * .5 + .045 * saw + .022 * noise(p, 5.5, seed) + .010 * noise(p, 17., seed + 1); i = np.maximum(a, b) + thick * .5; d = smax(o, -i, .05); return smax(d, np.maximum(x - hx, z - hz) + .03 * noise(p, 7., 4), .06)
    v, F = mc(f, (X0 - .3, eave - .6, Z0 - .3), (X1 + .3, top + .7, Z1 + .3), .085, 9500); v = v.astype(float); n = normals(v, F); q = noise(v, 1.1, seed) * .6 + noise(v, 4.7, seed + 2) * .4; low = ss(eave + .5, eave - .1, v[:, 1]); under = ss(.1, -.4, n[:, 1]); c = straw * (1 + .10 * q)[:, None] * (1 + .12 * low * (1 - under))[:, None]; c = c + (old - c) * (ss(-.1, .5, noise(v, .7, seed + 5)) * wear)[:, None]
    mend = np.zeros(len(v))
    for k in range(patches):      # mended with fresh straw
        a, b, w_, h_ = r.uniform(-.55, .55) * hx + cx, eave + r.uniform(.8, .55 * (top - eave)), r.uniform(.55, .95), r.uniform(.35, .6); zz = (1 if k % 2 == 0 else -1); m = ss(.22, -.22, np.maximum(np.abs(v[:, 0] - a) - w_ + .10 * noise(v, 9., k), np.abs(v[:, 1] - b) - h_ + .08 * noise(v, 7., k))) * (np.sign(v[:, 2] - cz) == zz); mend = np.maximum(mend, m)
    c = c * (1 - .55 * under)[:, None]; P.solid(v, F, np.clip(c, 0, 1), wet=np.where(under > .3, 0, .82) * (1 - .8 * mend), stain=mend, what=1)
    # straw: strokes that run down the slope, shorter and darker along the cut edge
    e = .04; tri = v[F].mean(1); tn = unit(np.cross(v[F[:, 1]] - v[F[:, 0]], v[F[:, 2]] - v[F[:, 0]])); ok = np.where(tn[:, 1] > .25)[0]; area = np.linalg.norm(np.cross(v[F[ok, 1]] - v[F[ok, 0]], v[F[ok, 2]] - v[F[ok, 0]]), axis=1); 
    for i in r.choice(ok, 1150, p=area / area.sum()):
        m, nn = tri[i], tn[i]; dn = unit(np.array([0, -1., 0]) - nn * -nn[1]); s = np.cross(nn, dn); L = r.uniform(.16, .42); pts = m + np.linspace(-.5, .5, 5)[:, None] * dn * L + s * r.normal(0, .035) * np.linspace(-.5, .5, 5)[:, None] + s * r.normal(0, .003, 5)[:, None]
        for _ in range(3): pts = pts - nn * np.clip(f(pts.astype(np.float32)), -.05, .05)[:, None]
        P.line(pts, r.uniform(.5, 1.0), nn, lift=.012, tone=r.uniform(.25, .7))
    for side in range(4):
        L = (X1 - X0) if side % 2 == 0 else (Z1 - Z0); nn = np.array([[0, 0, 1.], [1, 0, 0], [0, 0, -1], [-1, 0, 0]][side]); 
        for s in np.arange(-L / 2 + .1, L / 2 - .1, .11):
            s = s + r.uniform(-.04, .04); b = np.array([cx + s, 0, cz + nn[2] * hz]) if side % 2 == 0 else np.array([cx + nn[0] * hx, 0, cz + s]); y = eave + r.uniform(-.13, .12); P.line([b + nn * .012 + np.array([0, y + .15, 0]), b + nn * .02 + np.array([r.normal(0, .015) * (side % 2 == 0), y - .08, r.normal(0, .015) * (side % 2)])], r.uniform(.6, 1.), nn, lift=.006, tone=r.uniform(.05, .4))
    # ridge: a cap of bark held by bamboo, with crossed timbers sitting astride it
    rl = max(hx - hz * t / te, .5); y = eave + hz * t + thick * .5 / cs * .55
    for s in (1, -1):
        for q in np.linspace(-rl - .25, rl + .25, 9)[:-1]: w = (2 * rl + .5) / 8; P.box((cx + q + w / 2, y - .10, cz + s * .26), (w * .97, .045, .66), rgb('5e5346') * r.uniform(.85, 1.1), turn('x', s * 47), rough=.006, seed=int(r.integers(1e5)))
    for zz, yy in ((0, .17), (.34, -.16), (-.34, -.16)): P.pole([(cx - rl - .42, y + yy, cz + zz), (cx, y + yy + .015, cz + zz), (cx + rl + .42, y + yy, cz + zz)], .045, BAMBOO * .9, 7)
    for q in np.linspace(-rl, rl, max(3, int(2 * rl / .62) + 1)):
        for s in (1, -1): P.beam((cx + q + s * .04, y - .42, cz + s * .56), (cx + q + s * .04, y + .50, cz - s * .24), .09, .10, H.wood * 1.05, rough=.004, up=(1, 0, 0), seed=int(r.integers(1e5)))
    for x in np.arange(X0 + .25, X1 - .2, .55):     # rafters under the eaves
        L = min(1.2, (hx - abs(x - cx)) * te / t - .55)
        for s in (1, -1): P.pole([(x, eave - .12, cz + s * (hz - .12)), (x, eave - .16 + max(L, .25) * t, cz + s * (hz - .12 - max(L, .25)))], .045, H.wood * .9, 6) if L > .3 else 0
    for z in np.arange(Z0 + .4, Z1 - .3, .6):
        L = min(1.0, (hz - abs(z - cz)) * t / te - .55)
        for s in (1, -1): P.pole([(cx + s * (hx - .12), eave - .12, z), (cx + s * (hx - .12 - max(L, .25)), eave - .16 + max(L, .25) * te, z)], .045, H.wood * .9, 6) if L > .3 else 0

def boards_roof(H, x0, x1, z0, z1, eave, pitch, over=.75, load=16):
    """split boards laid loose in rows, held down by poles and stones"""
    P, r = H.P, H.r; X0, X1 = x0 - over * .8, x1 + over * .8; cz = (z0 + z1) / 2; hz = (z1 - z0) / 2 + over; t = np.tan(np.radians(pitch)); L = hz / np.cos(np.radians(pitch)); rows = int(np.ceil(L / .62)); top = eave + hz * t
    for s in (1, -1):
        M = turn('x', s * pitch) if True else None; along = np.array([0, -np.sin(np.radians(pitch)), s * np.cos(np.radians(pitch))]); nn = np.array([0, np.cos(np.radians(pitch)), s * np.sin(np.radians(pitch))]); peak = np.array([0, top, cz])
        for k in range(rows):
            x = X0 - r.uniform(0, .1); m = (k + .5) * L / rows
            while x < X1: w = r.uniform(.17, .30); c = GREY * r.uniform(.74, 1.12) * np.array([1, .985, .96]); P.box(peak + np.array([x + w / 2, 0, 0]) + along * (m + r.uniform(-.04, .05)) + nn * (.05 + .022 * (rows - k) * 0 + .018 * (k % 2) + r.uniform(0, .012)), (w * .96, .024, L / rows + .16), c, turn('x', s * pitch - s * 2.2 if s > 0 else s * pitch + 2.2) @ turn('y', r.normal(0, .6)), rough=.004, seed=int(r.integers(1e6))); (grain(P, peak + np.array([x + w / 2, 0, 0]) + along * (m - .3) + nn * .085, peak + np.array([x + w / 2, 0, 0]) + along * (m + .3) + nn * .085, w, nn, r, 1, .35) if r.uniform() < .7 else 0); x += w
        for q in (.22, .56, .90): P.pole([peak + np.array([x, .006 * np.sin(x * 3), 0]) + along * L * q + nn * .125 for x in np.linspace(X0 - .12, X1 + .12, 5)], .035, BAMBOO * .8, 6)
        xs = np.linspace(X0 + .3, X1 - .3, load // 2)
        for i, x in enumerate(xs): q = (.22, .56, .90)[(i * 2 + (s > 0)) % 3]; stone(P, peak + np.array([x + r.uniform(-.15, .15), 0, 0]) + along * (L * q - .10) + nn * .17, r.uniform(.24, .40), r.uniform(.16, .24), r)
        P.box(peak + np.array([(X0 + X1) / 2, 0, 0]) + along * (L / 2) + nn * .012, (X1 - X0 - .06, .02, L - .05), DARK * 1.3, turn('x', s * pitch), wet=0)      # keeps the light out
        for x in np.arange(X0 + .15, X1, .62): P.beam(peak + np.array([x, -.06, 0]) + along * .1, peak + np.array([x, -.06, 0]) + along * (L - .04), .06, .08, H.wood * .9)
    for w in (-1, 1): P.box((0 * w + (X0 + X1) / 2, top + .11, cz + w * .10), (X1 - X0 + .1, .03, .26), GREY * .8, turn('x', w * pitch * 1.15), rough=.004)
    P.pole([(X0 - .15, top + .17, cz), ((X0 + X1) / 2, top + .165, cz), (X1 + .15, top + .17, cz)], .05, BAMBOO * .8, 7)
    for x, n in ((x0, -1), (x1, 1)):          # gable walls under the roof
        k = 9
        for i in range(k):
            z = z0 + (z1 - z0) * (i + .5) / k; h = (hz - abs(z - cz)) * t + eave - .12 - 2.32
            if h > .05: P.box((x, 2.32 + h / 2, z), (.03, h, (z1 - z0) / k * .95), GREY * r.uniform(.66, .95), rough=.003, seed=i)

def frame(H, x0, x1, z0, z1, walls, y1=2.18):
    """posts and walls round a rectangle. walls = lists of (length share, kind) for front, right, back, left, walking with the outside on the right"""
    P = H.P; C = [(x0, z1), (x1, z1), (x1, z0), (x0, z0)]; back = [(C[1], C[0]), (C[2], C[1]), (C[3], C[2]), (C[0], C[3])]
    for (a, b), L in zip([(C[0], C[1]), (C[1], C[2]), (C[2], C[3]), (C[3], C[0])], walls):
        a, b = np.array(a, float), np.array(b, float); tot = sum(w for w, _ in L); s = 0
        for i, (w, kind) in enumerate(L):
            p, q = a + (b - a) * s / tot, a + (b - a) * (s + w) / tot; H.bay(q, p, kind, y1=y1) if False else H.bay(p, q, kind, y1=y1); s += w
            H.post(p[0], p[1], y1 + .25)
        P.beam((a[0], y1 + .09, a[1]), (b[0], y1 + .09, b[1]), .15, .20, H.wood, rough=.004); P.beam((a[0], y1 - .02, a[1]), (b[0], y1 - .02, b[1]), .10, .06, H.wood * 1.1)
def farmhouse(name, seed, mirror=False, side='store', cloth='4f6a86', front=('shoji', 'shoji', 'door', 'half'), W=7.6, D=5.0, pitch=46., roof={}):
    H = House(name, seed); r = H.r; x0, x1, z0, z1 = -W / 2, W / 2, -D / 2, D / 2; kinds = list(front); shares = [1.9, 1.9, 1.3, 2.0]
    frame(H, x0, x1, z0, z1, [list(zip(shares, kinds)), [(1.3, 'half'), (D - 1.6, 'plaster'), (.3, 'plaster')] if side else [(1.7, 'window'), (1.7, 'half')], [(1.8, 'half'), (1.8, 'window'), (1.8, 'boards'), (1.8, 'half')], [(1.7, 'plaster'), (1.7, 'boards')]])
    s = 0; tot = sum(shares); run = None
    for w, k in zip(shares, kinds):
        a, b = x0 + W * s / tot, x0 + W * (s + w) / tot; s += w
        if k == 'door': cloth and H.cloth((a + .1, z1 + .12), (b - .1, z1 + .12), 2.10, .62, rgb(cloth)); H.step((a + b) / 2, z1 + .42, 1.0, .16)
        if k in ('shoji', 'open', 'shut'): run = (min(a, run[0]) if run else a, max(b, run[1]) if run else b)
    if run: H.veranda(run[0], run[1], z1 + .02); H.step(sum(run) / 2, z1 + 1.28, .85, .2)
    thatch(H, x0, x1, z0, z1, 2.52, pitch, seed=seed, **{**dict(gable=9), **roof})
    if side:
        a, b = x1 + .02, x1 + 2.1; q0, q1 = z0 + .3, z1 - 1.3
        for x in (b,): [H.post(x, z, 1.85, .11) for z in (q0, (q0 + q1) / 2, q1)]
        if side == 'store':
            H.bay((b, q1), (b, q0), 'boards', .1, 1.80)
            for z, sg in ((q0, -1), (q1, 1)):         # its short walls follow the slope of the roof
                sheet(H.P, (a, -.7, z - sg * .06), (b - a, 0, 0), (0, .9, 0), (0, 0, sg), 2, 1, DARK, wet=0)
                for i in range(11): x = a + (i + .5) * (b - a) / 11; t = 2.10 - (x - (a + b) / 2 - .12) * .306 - .03; H.P.box((x, (t + .1) / 2, z), ((b - a) / 11 * .96, t - .1, .035), GREY * r.uniform(.68, 1.), rough=.003, seed=i)
                for y in (.55, 1.45): H.P.beam((a, y, z + sg * .035), (b, y, z + sg * .035), .03, .06, H.wood)
        else: firewood(H.P, (a + .45, 0, (q0 + q1) / 2), 1.9, 1.1, r)
        M = turn('z', -17); n = int((q1 - q0 + .7) / .24)
        for i in range(n): H.P.box(((a + b) / 2 + .12, 2.08, q0 - .3 + (i + .5) * .24), (2.75, .03, .235), GREY * r.uniform(.75, 1.08), M, rough=.005, seed=i)
        for q in (.25, .75): H.P.pole([((a + b) / 2 + .12 + (q - .5) * 2.5 * .956, 2.12 - (q - .5) * 2.5 * .292, z) for z in (q0 - .4, (q0 + q1) / 2, q1 + .5)], .03, BAMBOO * .8, 6)
        for i in range(4): o = r.uniform(-.5, .95); stone(H.P, ((a + b) / 2 + .12 + o, 2.13 - o * .306, q0 + (i + .5) * (q1 - q0) / 4), .24, .15, r)
        H.P.beam((b, 1.80, q0 - .2), (b, 1.80, q1 + .3), .10, .12, H.wood)
    return flip(H.P) if mirror else H.P
def townhouse(name, seed, mirror=False, cloth='9a4f3e', front=('half', 'door', 'window'), veranda=False, W=5.6, D=4.2, pitch=25., lean=False, mark=None):
    H = House(name, seed); r = H.r; x0, x1, z0, z1 = -W / 2, W / 2, -D / 2, D / 2; shares = [1.9, 1.3, 2.0]
    frame(H, x0, x1, z0, z1, [list(zip(shares, front)), [(2, 'plaster'), (2, 'half')], [(1.7, 'half'), (1.7, 'boards'), (1.7, 'half')], [(2, 'window'), (2, 'plaster')]]); s = 0; tot = sum(shares)
    for w, k in zip(shares, front):
        a, b = x0 + W * s / tot, x0 + W * (s + w) / tot; s += w
        if k == 'door': cloth and H.cloth((a + .1, z1 + .12), (b - .1, z1 + .12), 2.10, .75, rgb(cloth), 4, mark); H.step((a + b) / 2, z1 + .45, .95, .16)
        if k in ('shoji', 'shut') : H.veranda(a, b, z1 + .02, .8)
    boards_roof(H, x0, x1, z0, z1, 2.42, pitch)
    if lean:       # a small open shed on the side, for barrels and wood
        a, b = x1, x1 + 1.7; [H.post(b, z, 1.70, .10) for z in (z0 + .5, z1 - .5)]; H.P.beam((b, 1.68, z0 + .2), (b, 1.68, z1 - .2), .09, .11, H.wood); firewood(H.P, (a + .42, 0, z0 + 1.2), 1.7, .85, r)
        for i in range(int((D - .4) / .25)): H.P.box(((a + b) / 2 + .10, 1.93, z0 + .2 + (i + .5) * .25), (2.15, .03, .245), GREY * r.uniform(.72, 1.05), turn('z', -15), rough=.005, seed=i)
    return flip(H.P) if mirror else H.P
def flip(P): Q = Piece(P.name); Q.add(P, M=np.diag([-1., 1, 1])); return Q
def firewood(P, at, length, high, r):
    y = 0.; k = 0
    while y < high:
        for z in np.arange(-length / 2 + .07 + .07 * (k % 2), length / 2 - .05, .145): R = r.uniform(.055, .082); P.pole([(at[0] - .24 + r.uniform(-.03, .03), at[1] + y + .07, at[2] + z), (at[0] + .24, at[1] + y + .07, at[2] + z)], R, np.array([rgb('b39c74') * r.uniform(.8, 1.05), rgb('b39c74') * .9]) if False else rgb('7c6549') * r.uniform(.8, 1.15), 6, soft=False)
        y += .128; k += 1
HOUSES = dict(farm_a=lambda: farmhouse('farm_a', 3, W=8.0, D=5.2, roof=dict(patches=2)),
    farm_b=lambda: farmhouse('farm_b', 14, True, 'wood', None, ('half', 'door', 'shoji', 'shut'), W=6.3, D=4.6, pitch=50., roof=dict(gable=4, straw=rgb('77725f'), old=rgb('5d6146'), wear=.95)),
    farm_c=lambda: farmhouse('farm_c', 25, False, None, '745a68', ('window', 'shoji', 'shoji', 'door'), W=7.2, D=5.4, pitch=43., roof=dict(gable=16, straw=rgb('7d6a4f'), old=rgb('5f5646'), patches=4)),
    town_a=lambda: townhouse('town_a', 6, W=5.4, mark='river'), town_b=lambda: townhouse('town_b', 17, True, None, ('shoji', 'door', 'half'), W=4.8, D=4.4, pitch=29., lean=True), town_c=lambda: townhouse('town_c', 28, False, '4f6a86', ('door', 'window', 'boards'), W=6.6, D=4.0, pitch=22., mark='hill'))
if __name__ == '__main__':
    import time
    for n, f in HOUSES.items():
        if len(sys.argv) > 1 and n not in sys.argv[1:]: continue
        t = time.time(); p = f(); save(Path(__file__).parent / f'out/{n}.glb', p); lo, hi = p.bounds(); print(n, p.tris(), lo.round(1), hi.round(1), round(time.time() - t, 1), 's')
