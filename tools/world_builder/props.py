"""Everything that stands around the houses, the shrine gate, and what Ganzo has collected in his yard."""
from village import *
RED, RUST = rgb('8d4c3e'), rgb('6d3a2c'); CLAYPOT = rgb('6f5442'); IRON = rgb('46444a')
R_ = lambda s: np.random.default_rng(s)

def lathe(P, at, prof, color, side=18, M=None, wet=.5, seam=()):
    """a turned shape: prof = (radius, height) from the bottom up"""
    prof = np.asarray(prof, float); a = np.linspace(0, 2 * np.pi, side, endpoint=False); V = np.stack([prof[:, 0][:, None] * np.cos(a), np.repeat(prof[:, 1][:, None], side, 1), prof[:, 0][:, None] * np.sin(a)], -1).reshape(-1, 3); F = []
    for i in range(len(prof) - 1):
        for j in range(side): A = i * side + j; B = i * side + (j + 1) % side; F += [[A, A + side, B], [B, A + side, B + side]]
    F = np.array(F); c = V.mean(0); q = V[F]; 
    if np.einsum('ij,ij->i', q[:, 0] - c, np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])).sum() < 0: F = F[:, ::-1]
    M = np.eye(3) if M is None else M; col = np.broadcast_to(np.asarray(color, float), (len(prof), 3)) if np.ndim(color) < 2 else np.asarray(color, float); col = np.repeat(col, side, 0) * (1 + .06 * noise(V, 6., 3))[:, None]
    P.solid(V @ M.T + np.asarray(at, float), F, np.clip(col, 0, 1), wet=wet)
    for h, w in seam:
        r = np.interp(h, prof[:, 1], prof[:, 0]) if np.all(np.diff(prof[:, 1]) > 0) else prof[np.abs(prof[:, 1] - h).argmin(), 0]; b = np.linspace(0, 2 * np.pi, 25); L = np.stack([np.cos(b) * r, 0 * b + h, np.sin(b) * r], 1); P.line(L @ M.T + np.asarray(at, float), w, np.stack([np.cos(b), 0 * b, np.sin(b)], 1) @ M.T, lift=.004, taper=False)

def rope(P, pts, r, color=ROPE, twist=9., seed=0):
    """a straw rope: strands show as slanting strokes"""
    pts = np.asarray(pts, float); t = np.linspace(0, 1, len(pts)); n = max(len(pts), 14); q = CubicSpline(t, pts)(np.linspace(0, 1, n)) if len(pts) > 2 else np.linspace(pts[0], pts[-1], n); rr = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(np.atleast_1d(r))), np.atleast_1d(r)); P.pole(q, rr, color, 8, wet=.2); L = np.linalg.norm(np.diff(q, axis=0), axis=1).sum(); k = int(L / (rr.mean() * 1.5)); T = unit(np.gradient(q, axis=0)); u = np.linspace(0, 1, n)
    for i in range(k):
        s = np.linspace(i / k, min((i + 1.3) / k, 1), 6); c = np.stack([np.interp(s, u, q[:, a]) for a in range(3)], 1); d = np.stack([np.interp(s, u, T[:, a]) for a in range(3)], 1); B = unit(np.cross(d, [.13, 1, .2])); C = np.cross(d, B); R = np.interp(s, u, rr)
        for ph in (0, np.pi): a = np.linspace(0, 1.9, 6) + ph + .3; nn = B * np.cos(a)[:, None] + C * np.sin(a)[:, None]; P.line(c + nn * R[:, None], .8, nn, lift=.003, tone=.15)

def weathered(P, seed, bare=rgb('857664')):
    """wears the red paint off in long patches along the grain"""
    for a in P.s['paint']:
        c = a['c'][:, :3]
        if not ((c[:, 0] > c[:, 1] * 1.45) & (c[:, 0] > .3)).any(): continue
        for _ in range(6):         # more points along the timber, so the paint can flake
            F = a['F']; v = a['v']; e = np.stack([np.linalg.norm(v[F[:, i]] - v[F[:, (i + 1) % 3]], axis=1) for i in range(3)], 1); k = e.argmax(1); long = e.max(1) > .13
            if not long.any(): break
            G = np.take_along_axis(F, np.stack([k, (k + 1) % 3, (k + 2) % 3], 1), 1)[long]; n0 = len(v); m = {q: (a[q][G[:, 0]] + a[q][G[:, 1]]) / 2 for q in ('v', 'n', 'c', 'uv', 'uv2')}
            for q in m: a[q] = np.vstack([a[q], m[q]])
            i = n0 + np.arange(len(G)); a['F'] = np.vstack([F[~long], np.c_[G[:, 0], i, G[:, 2]], np.c_[i, G[:, 1], G[:, 2]]])
        c = a['c'][:, :3]; red = (c[:, 0] > c[:, 1] * 1.45) & (c[:, 0] > .3)
        if red.any(): v = a['v']; m = ss(-.10, .75, noise(v * [1, .55, 1], 2.3, seed) * .7 + noise(v * [1, .4, 1], 7., seed) * .4) * red; a['uv'][:, 0] = m; a['uv'][:, 1] = .75 * red
    return P
def gate():
    """the shrine gate at the edge of the forest: two leaning pillars, a curved top beam on a second beam, a tie beam that passes through and is wedged. 6 m"""
    P = Piece('gate'); r = R_(4); hw = 2.35; lean = .16; worn = lambda c: c
    for s in (-1, 1):
        q = np.linspace(-.8, 5.05, 12); pts = np.stack([s * (hw - lean * q / 5.05), q, 0 * q], 1); c = np.array([RED * (1 - .10 * (y > 4)) + (GREY * .95 - RED) * float(np.clip((1.5 - y) * .30 + .10 * np.sin(y * 9 + s), 0, .5)) for y in q]); P.pole(pts, .235, c, 14, wet=.5); lathe(P, (s * hw, 0, 0), [(.30, -.8), (.30, .52), (.285, .60), (.24, .62)], rgb('2f2b2a'), 14); stone(P, (s * hw, .02, .0), 1.15, .30, r)
        for a in np.linspace(0, 2 * np.pi, 11)[:-1]:
            nn = np.array([np.cos(a), 0, np.sin(a)]); y0 = r.uniform(.7, 3.2); y1 = y0 + r.uniform(.6, 1.7); P.line([(s * (hw - lean * y / 5.05), y, 0) + nn * .235 for y in np.linspace(y0, y1, 6)], r.uniform(.7, 1.3), nn, lift=.004, tone=r.uniform(.05, .3))
        P.box((s * (hw - lean * .74), 3.88, 0), (.20, .13, .56), rgb('4a3a2f')); 
    tie = 2.98; P.box((0, 3.70, 0), (2 * tie, .40, .20), RED * .93, rough=.004, seed=2); grain(P, (-tie, 3.70, .10), (tie, 3.70, .10), .4, (0, 0, 1), r, 7); grain(P, (tie, 3.70, -.10), (-tie, 3.70, -.10), .4, (0, 0, -1), r, 7)
    def top(y0, h, d, L, up, c, cut=.0):      # a beam whose ends rise a little and are cut at a slant
        x = np.linspace(-L, L, 17); V = []; 
        for i, a in enumerate(x):
            lift = up * (abs(a) / L) ** 3; e = cut * np.sign(a) * (abs(a) > L - 1e-6)
            for yy, zz in ((0, -.5), (0, .5), (1, .5), (1, -.5)): V.append((a + e * (yy - .5), y0 + lift + yy * h, zz * d * (1.06 if yy else .94)))
        V = np.array(V); F = []
        for i in range(16):
            for j in range(4): A = i * 4 + j; B = i * 4 + (j + 1) % 4; F += [[A, B, A + 4], [B, B + 4, A + 4]]
        F += [[0, 2, 1], [0, 3, 2], [64, 65, 66], [64, 66, 67]]; F = np.array(F); q = V[F]; m = V.mean(0)
        if np.einsum('ij,ij->i', q[:, 0] - m, np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])).sum() < 0: F = F[:, ::-1]
        sm = V - np.stack([V[:, 0], np.repeat(V.reshape(-1, 4, 3)[:, :, 1].mean(1), 4), 0 * V[:, 0]], 1); sm = unit(sm * [0, 1 / h, 1 / d] + np.c_[np.sign(V[:, 0]) * (np.abs(V[:, 0]) > L - .3) * .5, 0 * V[:, 0], 0 * V[:, 0]]); P.solid(V, F, c, soft=False, ink=sm)
    top(5.00, .30, .34, 3.15, .16, RED * .90, .10); top(5.30, .27, .50, 3.55, .24, RED * 1.02, .16); top(5.56, .09, .66, 3.66, .26, rgb('3a3432'), .06)
    P.box((0, 4.42, 0), (.30, 1.20, .16), RED * .85); P.box((0, 4.44, .13), (.52, .78, .05), rgb('54443a')); P.box((0, 4.44, .15), (.40, .64, .05), rgb('b09b6c'))
    for x, y, h in ((-.05, 4.62, .16), (.06, 4.45, .20), (-.02, 4.28, .14)): P.line([(x - .09, y, .18), (x, y + .03, .18), (x + .09, y - .02, .18)], 1.6, (0, 0, 1)); P.line([(x + .02, y + h / 2, .18), (x, y, .18), (x - .05, y - h / 2, .18)], 1.5, (0, 0, 1))
    rope(P, [(-2.1, 3.42, .14), (-1.1, 3.02, .20), (0, 2.88, .22), (1.1, 3.02, .20), (2.1, 3.42, .14)], [.05, .10, .13, .10, .05]); weathered(P, 5)
    for x, y in ((-1.35, 3.02), (-.45, 2.82), (.45, 2.82), (1.35, 3.02)): paper(P, (x, y, .23), r); tassel(P, (x + .45 * (1 if x < 0 else -1) * .5, y - .02 if abs(x) > 1 else y, .22), r)
    return P
def paper(P, at, r):      # folded white paper strips that mark a sacred place
    x, y, z = at; w = .10; c = rgb('d8d0bd')
    for i in range(4): o = .055 * (1 if i % 2 else -1); q = np.array([(x + o - w / 2, y - i * .13, z), (x + o + w / 2, y - i * .13 - .03, z), (x + o + w / 2, y - i * .13 - .17, z + .01), (x + o - w / 2, y - i * .13 - .14, z + .01)]); P.solid(np.vstack([q, q - [0, 0, .006]]), [[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7]], c * (1 - .05 * (i % 2)), ink=np.vstack([unit(q - q.mean(0) + [0, 0, .02]), unit(q - q.mean(0) - [0, 0, .02])]), wet=0)
def tassel(P, at, r):
    x, y, z = at
    for i in range(5): P.pole([(x + r.normal(0, .008), y, z), (x + r.normal(0, .02), y - .18, z), (x + r.normal(0, .04), y - r.uniform(.3, .4), z + r.normal(0, .02))], [.016, .013, .004], ROPE * r.uniform(.85, 1.05), 5, wet=0)

def lantern():
    """a stone lantern, 1.65 m, with a light in it"""
    P = Piece('lantern'); r = R_(7); S = rgb('8f8b80'); lathe(P, (0, 0, 0), [(.0, -.4), (.36, -.4), (.36, .10), (.31, .17), (.17, .22), (.135, .30), (.125, .62), (.155, .66), (.155, .72), (.125, .76), (.135, .98), (.17, 1.02), (.27, 1.10), (.28, 1.17), (.0, 1.17)], S, 12, wet=.9)
    for a in range(4): c, s = np.cos(a * np.pi / 2 + .785), np.sin(a * np.pi / 2 + .785); P.box((c * .20, 1.30, s * .20), (.07, .28, .07), S * .95, turn('y', -a * 90 - 45), rough=.004, seed=a)
    P.solid(*boxmesh((0, 1.30, 0), (.23, .24, .23)), rgb('e9b765'), soft=False, kind='glow'); 
    for a in range(4): n = np.array([[0, 0, 1.], [1, 0, 0], [0, 0, -1], [-1, 0, 0]][a]); s = np.cross([0, 1, 0], n); [P.line([n * .118 + s * o + [0, 1.18, 0], n * .118 + s * o + [0, 1.42, 0]], .9, n, taper=False) for o in (-.04, .04)]; P.line([n * .118 - s * .11 + [0, 1.30, 0], n * .118 + s * .11 + [0, 1.30, 0]], .9, n, taper=False)
    v = []; 
    for h, w, e in ((1.44, .30, .0), (1.47, .40, .045), (1.53, .36, .03), (1.62, .17, .0), (1.66, .08, .0)):       # hipped cap with lifted corners
        for i in range(16): a = 2 * np.pi * i / 16 + np.pi / 4; k = 1 / max(abs(np.cos(a)), abs(np.sin(a))); v.append((np.cos(a) * k * w, h + e * (k - 1) * 2.4, np.sin(a) * k * w))
    v = np.array(v); F = [];
    for i in range(4):
        for j in range(16): A = i * 16 + j; B = i * 16 + (j + 1) % 16; F += [[A, A + 16, B], [B, A + 16, B + 16]]
    v = np.vstack([v, [0, 1.44, 0], [0, 1.67, 0]]); F += [[80, j, (j + 1) % 16] for j in range(16)] + [[81, 64 + (j + 1) % 16, 64 + j] for j in range(16)]; F = np.array(F); q = v[F]; F = F if np.einsum('ij,ij->i', q[:, 0] - [0, 1.5, 0], np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])).sum() > 0 else F[:, ::-1]; P.solid(v, F, S * .97, soft=False); lathe(P, (0, 1.64, 0), [(.05, 0), (.075, .05), (.06, .11), (.0, .17)], S, 10); return P
def boxmesh(at, size):
    q = np.array([(x, y, z) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]) * size + np.asarray(at); F = np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]]); return q, F
def bucket(P, at, R=.17, h=.24, r=None, M=None, handle=True):
    lathe(P, at, [(.0, .0), (R * .86, 0), (R, h), (R * .90, h), (R * .80, .03), (0, .03)], rgb('9a8160'), 14, M, seam=((.05, 1.1), (h * .78, 1.1))); M = np.eye(3) if M is None else M
    if handle: a = np.linspace(0, np.pi, 9); P.pole(np.stack([np.cos(a) * R * .97, h + np.sin(a) * R * .9, 0 * a], 1) @ M.T + np.asarray(at), .012, WOOD, 5)
def well():
    P = Piece('well'); r = R_(9)
    for k, (h, w) in enumerate(((-.12, .62), (.16, .60), (.42, .58))):
        for i in range(9): a = 2 * np.pi * (i + .5 * (k % 2)) / 9; stone(P, (np.cos(a) * w, h, np.sin(a) * w), .50, .30, r)
    lathe(P, (0, 0, 0), [(.0, .25), (.47, .25), (.47, .60), (.52, .60)], rgb('201d1b'), 16, wet=0)
    for a, b in (((-.70, -.62), (.70, -.62)), ((-.70, .62), (.70, .62)), ((-.62, -.70), (-.62, .70)), ((.62, -.70), (.62, .70))): y = .66 if a[1] == b[1] else .73; P.beam((a[0], y, a[1]), (b[0], y, b[1]), .12, .11, GREY * .95, rough=.005)
    for s in (-1, 1): P.box((s * .80, .95, 0), (.13, 2.9, .13), WOOD, rough=.006, seed=s + 3); stone(P, (s * .80, -.10, 0), .44, .48, r)
    P.beam((-1.05, 2.12, 0), (1.05, 2.12, 0), .12, .13, WOOD)
    for s in (1, -1):
        for i in range(8): P.box((-1.02 + (i + .5) * .255, 2.38, s * .36), (.245, .03, .86), GREY * r.uniform(.78, 1.05), turn('x', s * 27), rough=.004, seed=i)
        P.pole([(-1.1, 2.33, s * .52), (1.1, 2.33, s * .52)], .025, BAMBOO * .85, 6)
    P.pole([(-1.1, 2.60, 0), (1.1, 2.60, 0)], .04, BAMBOO * .85, 7); lathe(P, (-.045, 1.92, 0), [(.0, .0), (.13, .0), (.10, .045), (.13, .09), (0, .09)], WOOD * .9, 12, turn('z', -90)); rope(P, [(0, 1.92, .11), (0, 1.5, .115), (0, 1.13, .10)], .014); bucket(P, (0, .82, .10), .16, .22); P.pole([(0, 2.12, 0), (0, 1.90, 0)], .015, IRON, 5); return P
def fence(name='fence', n=2.0, seed=3, broken=False):
    """bamboo lattice fence, 85 cm, one 2 m length"""
    P = Piece(name); r = R_(seed); P.pole([(0, -.5, 0), (0, .95, 0)], .055, WOOD, 7, soft=True)
    for y in (.22, .50, .78): P.pole([(0, y, .03), (n / 2, y + r.uniform(-.012, .012), .03), (n + .04, y, .03)], .021, BAMBOO * r.uniform(.85, 1.05), 6)
    for i, x in enumerate(np.arange(.25, n - .05, .25)):
        t = .88 + r.uniform(-.05, .05); b = r.normal(0, .015)
        if broken and i in (3, 4): t *= .5; b = .12
        P.pole([(x, -.3, .0 if i % 2 else .058), (x + b, t, .0 if i % 2 else .058)], .019, BAMBOO * r.uniform(.82, 1.08), 6); [P.pole([(x - .025 + b * y, y - .02, .055), (x + .025 + b * y, y + .02, .055)], .009, rgb('3a3029'), 4) for y in (.22, .50, .78) if y < t]
    return P
def tawara(P, at, M, r, L=.74, R=.23):      # a straw rice bale: straw along its length, straw ropes round it, ragged ends
    prof = [(0, .02), (R * .60, .015), (R * .90, .05), (R * .98, .13), (R * 1.0, L * .3), (R * 1.03, L * .5), (R * 1.0, L * .7), (R * .98, L - .13), (R * .90, L - .05), (R * .60, L - .015), (0, L - .02)]; T = STRAW * r.uniform(.92, 1.08); lathe(P, at, prof, T, 16, M, wet=.1); at = np.asarray(at, float)
    for h in (.15, .29, L / 2, L - .29, L - .15): a = np.linspace(0, 2 * np.pi, 15); k = np.interp(h, [p[1] for p in prof[1:-1]], [p[0] for p in prof[1:-1]]) + .004; P.pole(np.stack([np.cos(a) * k, 0 * a + h, np.sin(a) * k], 1) @ M.T + at, .013, ROPE * .80, 5, cap_ends=False, wet=0)
    for i in range(80): a = r.uniform(0, 6.28); y = r.uniform(.04, L - .22); nn = np.array([np.cos(a), 0, np.sin(a)]); q = np.array([nn * R * 1.025 + [r.normal(0, .003), y + t * r.uniform(.10, .20), r.normal(0, .003)] for t in np.linspace(0, 1, 4)]); P.line(q @ M.T + at, .7, M @ nn, tone=r.uniform(.2, .6))
    for e, y in ((-1, .03), (1, L - .03)):
        for i in range(22): a = r.uniform(0, 6.28); k = R * r.uniform(.55, .95); q = np.array([(np.cos(a) * k, y, np.sin(a) * k), (np.cos(a) * k * 1.05, y + e * r.uniform(.03, .08), np.sin(a) * k * 1.05)]); P.pole(q @ M.T + at, [.010, .003], T * r.uniform(.8, 1.05), 4, wet=0)
def bales():
    P = Piece('bales'); r = R_(11); M = turn('z', 90)
    for x, y in ((0, .22), (0, .22), (0, .22)): pass
    for i, (z, y) in enumerate(((-.47, .22), (0, .22), (.47, .22), (-.235, .60), (.235, .60))): tawara(P, (.36 + r.uniform(-.04, .04), y, z), M, r)
    return P
def jars():
    P = Piece('jars'); r = R_(12)
    for x, z, s, c in ((0, 0, 1., CLAYPOT), (.52, .12, .82, CLAYPOT * 1.15), (.20, .50, .55, rgb('7d766a'))): lathe(P, (x, -.02, z), np.array([(0, 0), (.17, 0), (.27, .16), (.31, .36), (.27, .56), (.17, .66), (.20, .72), (.17, .72), (.14, .64), (0, .60)]) * s, [c * .8, c * .8, c * .92, c, c * 1.08, c * .7, c * .7, c * .6, c * .3, c * .25], 18, seam=((.52 * s, .9),))
    lathe(P, (0, .68, 0), [(0, 0), (.23, 0), (.23, .03), (0, .035)], WOOD, 14); P.box((0, .73, 0), (.40, .03, .05), WOOD * .8); return P
def tub(): P = Piece('tub'); lathe(P, (0, 0, 0), [(0, 0), (.40, 0), (.45, .52), (.415, .52), (.38, .06), (0, .06)], rgb('9a8160'), 20, seam=((.10, 2.), (.40, 2.))); lathe(P, (0, .40, 0), [(0, 0), (.40, 0)], rgb('4b5a58'), 20, wet=0); [P.line([(np.cos(a) * .412, .04, np.sin(a) * .412), (np.cos(a) * .452, .5, np.sin(a) * .452)], .8, (np.cos(a), 0, np.sin(a)), tone=.1, taper=False) for a in np.linspace(0, 2 * np.pi, 19)[:-1]]; return P
def wood(): P = Piece('woodpile'); r = R_(14); firewood(P, (0, 0, 0), 2.1, 1.0, r); [P.pole([(0, -.4, s * 1.12), (0, 1.25, s * 1.12)], .045, WOOD, 7) for s in (-1, 1)]; [P.box((.0 + r.uniform(-.02, .02), 1.12, (i - 2.5) * .40), (.75, .03, .39), GREY * r.uniform(.8, 1.), turn('z', 6), rough=.004, seed=i) for i in range(6)]; return P
def rack():
    """rice drying on poles"""
    P = Piece('rice_rack'); r = R_(15)
    for x in (-1.5, 0, 1.5): P.pole([(x - .02, -.3, -.55), (x, 1.75, .04)], .04, WOOD, 6); P.pole([(x + .02, -.3, .55), (x, 1.75, -.04)], .04, WOOD, 6)
    for y in (.95, 1.62):
        P.pole([(-1.85, y, 0), (0, y - .02, 0), (1.85, y, 0)], .032, BAMBOO, 7)
        for x in np.arange(-1.65, 1.7, .165):
            for s in (-1, 1):
                L = r.uniform(.50, .62); c = STRAW * r.uniform(.85, 1.08); P.pole([(x + r.normal(0, .01), y + .045, 0), (x, y - .06, s * .07), (x + r.normal(0, .02), y - .30, s * .11), (x + r.normal(0, .03), y - L, s * .14)], [.025, .05, .075, .05], c, 7, wet=.1)
                for k in range(3): o = r.uniform(-.05, .05); P.line([(x + o, y - .15, s * .155), (x + o * 1.3, y - L * .95, s * .19)], .7, (0, .1, s), tone=.3)
    return P
def cart():
    """a two-wheeled hand cart, resting on its shafts"""
    P = Piece('cart'); r = R_(16); M = turn('x', 0)
    for s in (-1, 1): P.beam((s * .42, .62, -1.0), (s * .36, .30, 1.75), .08, .09, WOOD, rough=.003)
    for i in range(9): z = -.95 + i * .20; P.box((0, .66 - .118 * (z + 1.0), z), (.98, .03, .18), GREY * r.uniform(.8, 1.05), turn('x', 6.6), rough=.004, seed=i)
    P.beam((-.36, .32, 1.70), (.36, .32, 1.70), .05, .06, WOOD); P.beam((-.62, .50, -.1), (.62, .50, -.1), .08, .09, WOOD * .9)
    for s in (-1, 1):
        a = np.linspace(0, 2 * np.pi, 25); c = np.array([s * .60, .48, -.1]); P.pole(np.stack([0 * a, np.sin(a) * .46, np.cos(a) * .46], 1) + c, .042, WOOD * 1.05, 6, cap_ends=False); lathe(P, c - [s * .09, 0, 0], [(0, 0), (.09, 0), (.09, .18), (0, .18)], WOOD * .85, 10, turn('z', -90 * s)); [P.beam(c, c + np.array([0, np.sin(b), np.cos(b)]) * .44, .035, .045, WOOD * 1.1) for b in np.arange(0, 6.2, np.pi / 4)]
    return P
def bench(): P = Piece('bench'); r = R_(18); [P.box((0, .42, (i - 1) * .13), (1.55, .05, .125), GREY * r.uniform(.9, 1.1), rough=.004, seed=i) for i in range(3)]; [P.box((x, .18, 0), (.08, .46, .34), WOOD, rough=.003) for x in (-.6, .6)]; P.beam((-.6, .22, 0), (.6, .22, 0), .05, .06, WOOD); return P
def baskets():
    P = Piece('baskets'); r = R_(19)
    for x, z, R, h in ((0, 0, .27, .34), (.50, .16, .20, .22)):
        lathe(P, (x, 0, z), [(0, 0), (R * .75, 0), (R, h * .6), (R * .96, h), (R * .90, h), (R * .7, .04), (0, .04)], rgb('a48a58'), 18, seam=((h * .98, 2.),))
        for y in np.linspace(.04, h * .9, 5): a = np.linspace(0, 2 * np.pi, 33); w = np.interp(y, [0, h * .6, h], [R * .75, R, R * .96]); P.line(np.stack([x + np.cos(a) * w, y + .012 * np.sin(a * 8), z + np.sin(a) * w], 1), .7, np.stack([np.cos(a), 0 * a, np.sin(a)], 1), taper=False, tone=.2)
        for i in range(9): a, q = r.uniform(0, 6.28), r.uniform(0, R * .6); lathe(P, (x + np.cos(a) * q, h * .80, z + np.sin(a) * q), [(0, 0), (.05, .02), (.06, .06), (.03, .10), (0, .10)], rgb('a65f34') * r.uniform(.85, 1.1), 8)
    return P
def tools():
    """hoe, rake and broom leaning together; stands against a wall at z = 0"""
    P = Piece('tools'); r = R_(20)
    for x, h, k in ((-.3, 1.45, 0), (0, 1.6, 1), (.3, 1.4, 2)):
        a, b = np.array([x, 0, .42]), np.array([x + r.uniform(-.05, .05), h, .04]); P.pole([a if k != 2 else b, b if k != 2 else a], .017, BAMBOO if k == 2 else WOOD * 1.1, 6)
        if k == 0: P.box(b + [0, -.02, .08], (.13, .025, .26), IRON, turn('x', 14))
        if k == 1: P.box(b + [0, 0, .02], (.42, .04, .05), WOOD); [P.box(b + [o, -.01, .09], (.02, .025, .13), WOOD, turn('x', 8)) for o in np.linspace(-.19, .19, 7)]
        if k == 2:
            for i in range(16): P.pole([a + (b - a) * .30, a + (b - a) * .10 + [r.normal(0, .035), 0, r.normal(0, .02)], a + [r.normal(0, .08), .0, r.normal(0, .035)]], [.016, .010, .003], STRAW * r.uniform(.7, .95), 5, wet=0)
    return P
def washing():
    """cloth drying on a bamboo pole"""
    H = House('washing', 21); P, r = H.P, H.r
    for x in (-1.3, 1.3): P.pole([(x - .16, -.3, 0), (x + .06, 1.72, 0)], .03, WOOD, 6); P.pole([(x + .16, -.3, .05), (x - .06, 1.72, .05)], .03, WOOD, 6)
    H.cloth((1.15, .03), (.25, .03), 1.60, .95, rgb('5f6f7c'), 1, False); H.cloth((.10, .03), (-.35, .03), 1.60, .75, rgb('b7a98c'), 1, False); H.cloth((-.5, .03), (-1.15, .03), 1.60, 1.05, rgb('7b5b46'), 1, False); P.pole([(-1.6, 1.62, .03), (1.6, 1.62, .03)], .024, BAMBOO, 6); return P
def jizo():
    """small stone guardian with a faded red bib, and a little roof over him"""
    P = Piece('jizo'); r = R_(22); S = rgb('938e82'); lathe(P, (0, 0, .02), [(0, -.3), (.24, -.3), (.24, .12), (.20, .16), (.17, .17), (.185, .32), (.17, .48), (.12, .60), (.075, .64), (.11, .70), (.128, .78), (.11, .87), (.05, .92), (0, .925)], S, 16, wet=.8)
    for s in (-1, 1): P.line([(s * .055, .79, .143), (s * .035, .783, .150), (s * .018, .79, .150)], .8, (0, 0, 1))
    P.line([(-.022, .735, .143), (0, .731, .147), (.022, .735, .143)], .7, (0, 0, 1)); P.line([(-.10, .42, .185), (0, .39, .20), (.10, .42, .185)], .8, (0, 0, 1)); a = np.linspace(-1.35, 1.35, 9); t = np.linspace(0, 1, 5); A, T = np.meshgrid(a, t, indexing='ij'); R = .10 + .125 * T ** .7; y = .665 - .20 * T * (1 - .25 * (A / 1.35) ** 2); q = np.stack([np.sin(A) * R, y, .02 + np.cos(A) * R], -1); I = np.arange(A.size).reshape(A.shape); b, c, d, e = I[:-1, :-1].ravel(), I[1:, :-1].ravel(), I[1:, 1:].ravel(), I[:-1, 1:].ravel(); F = np.r_[np.c_[b, d, c], np.c_[b, e, d]]; v = q.reshape(-1, 3); F = F if normals(v, F)[:, 2].mean() > 0 else F[:, ::-1]; P.solid(np.vstack([v, v * [.97, 1, .97]]), np.vstack([F, F[:, ::-1] + len(v)]), RED * 1.05, wet=0)
    for x in (-.48, .48):
        for z in (-.33, .33): P.box((x, .55, z), (.07, 1.7, .07), WOOD, rough=.004)
    for s in (1, -1):
        for i in range(5): P.box((-.60 + (i + .5) * .24, 1.52, s * .27), (.23, .028, .66), GREY * r.uniform(.8, 1.05), turn('x', s * 30), rough=.004, seed=i)
    P.pole([(-.66, 1.70, 0), (.66, 1.70, 0)], .035, WOOD, 6); [P.beam((-.52, 1.40, z), (.52, 1.40, z), .06, .07, WOOD) for z in (-.33, .33)]; lathe(P, (.26, .0, .26), [(0, 0), (.045, 0), (.05, .07), (.042, .075), (0, .03)], rgb('8a5a44'), 10); return P
def signpost():
    """a square way marker with writing down its face"""
    P = Piece('signpost'); r = R_(23); P.box((0, .62, 0), (.20, 2.3, .20), GREY * .95, rough=.005); P.box((0, 1.80, 0), (.27, .05, .27), WOOD); P.box((0, 1.86, 0), (.17, .08, .17), WOOD * .9); grain(P, (-.02, .1, .10), (-.02, 1.7, .10), .2, (0, 0, 1), r, 2)
    for k, y in enumerate((1.55, 1.27, .99)):
        for i in range(3): P.line([(-.055 + .008 * i, y - i * .055, .104), (.058, y + .014 - i * .055, .104)], 1.4, (0, 0, 1))
        P.line([(.0 + .012 * (k % 2), y + .045, .105), (-.004, y - .06, .105), (-.05 if k % 2 else .045, y - .15, .105)], 1.5, (0, 0, 1))
    [stone(P, (np.cos(a) * .19, .02, np.sin(a) * .19), .2, .2, r) for a in (.4, 1.9, 3.3, 5.0)]; return P

# ---------- Ganzo's yard ----------
def fort(name, seed, L=4.6, h=2.7, stand=.55, side=1):
    """a length of the fort's wall. One part still stands to its full height under its board cap; the rest is smashed open, ribs showing."""
    P = Piece(name); r = R_(seed); th = .44; xb = -L / 2 + L * stand; steps = np.cumsum(r.uniform(.10, .26, 40)); drop = np.sort(r.uniform(.25, h * .92, 40)); drop[0] = .25
    def top(x):       # flat, then a broken edge that goes down in jagged steps
        x = np.asarray(x) * side; i = np.clip(np.searchsorted(steps * (L * (1 - stand)) / steps[14], x - xb), 0, 39); j = np.minimum(i * 3, 39); return np.where(x < xb, h, h - drop[j] * 1.0 + .22 * (np.sin(i * 91.7) > .3))
    def f(p): x, y, z = p[..., 0], p[..., 1], p[..., 2]; b = np.abs(z) - th / 2 * (1 - .06 * y) + .008 * noise(p, 5., seed); e = y - np.maximum(top(x + .05 * noise(p, 7., seed)), .35) - .03 * noise(p, 13, seed); return smax(smax(b, e, .015), np.maximum(np.abs(x) - L / 2, -.5 - y), .015)
    v, F = mc(f, (-L / 2 - .1, -.6, -.4), (L / 2 + .1, h + .15, .4), .05, 6500); v = v.astype(float); n = normals(v, F); q = noise(v, 1.6, seed) * .6 + noise(v, 4.6, seed) * .4; face = np.abs(n[:, 2]) > .6; gap = np.clip((xb + .25 - v[:, 0] * side) * 1.2, -1, .8); m = np.where(face, .5 + .42 * gap + .28 * (v[:, 1] / h - .45) + .22 * q, 0); c = CLAY * (1 + .08 * q)[:, None]; P.solid(v, F, np.clip(c, 0, 1), wet=.45, stain=np.clip(m, 0, 1), what=4)
    for z in (-1, 1):
        nn = np.array([0, 0, z * 1.]); P.beam((side * -L / 2, h - .30, z * th * .47), (side * (xb - .05), h - .30, z * th * .47), .05, .10, WOOD * .9, rough=.004)
        for i in range(5): x = side * (xb + r.uniform(-.5, .1)); y = r.uniform(.5, h - .5); k = [(x, y, z * th * .5)]; [k.append((k[-1][0] - side * r.uniform(.06, .16), k[-1][1] + r.uniform(-.14, .12), z * th * .5)) for _ in range(4)]; P.line(k, 1.2, nn, lift=.012)
    for x in np.arange(-L / 2 + .15, L / 2 - .05, .16):          # bamboo ribs left standing in the hole
        t = float(top(x)); 
        if x * side > xb - .1 and r.uniform() < .85: P.pole([(x, .3, 0), (x + r.normal(0, .015), min(t + r.uniform(.15, .75), h - .2), r.normal(0, .04))], .013, BAMBOO * .85, 5)
    for y in np.arange(.55, h - .3, .30): e = xb + r.uniform(.15, .42); P.pole([(side * (xb - .1), y, .02), (side * e, y + r.normal(0, .06), r.normal(.02, .05))], .012, BAMBOO * .8, 5)
    for x in (-L / 2 + .12, xb - .1): P.box((side * x, h / 2 - .1, 0), (.20, h + .35, .50), WOOD * .85, rough=.006, seed=int(seed + 50 + x * 10))
    for s in (1, -1):         # cap of boards
        k = int((xb + L / 2 + .25) / .24)
        for i in range(k): x = side * (-L / 2 - .15 + (i + .5) * .24); P.box((x, h + .17, s * .25), (.23, .03, .62), GREY * r.uniform(.72, 1.02), turn('x', s * 27) @ turn('y', r.normal(0, 1.2) + (r.normal(0, 7) if i > k - 3 else 0)), rough=.004, seed=i)
    P.pole([(side * (-L / 2 - .2), h + .32, 0), (side * (xb + .1), h + .31, 0)], .045, WOOD * .8, 7)
    for x in np.arange(-L / 2, L / 2 + .1, .45):
        for z in (-.30, .30): stone(P, (x + r.uniform(-.08, .08), .08 + r.uniform(-.06, .08), z), .62, .50, r)
    for i in range(26):       # rubble: lumps of wall thrown forward
        x = side * r.uniform(xb - .3, L / 2 + .3); z = abs(r.normal(.55, .55)) * (1 if r.uniform() < .8 else -1); w = r.uniform(.12, .42) * (1 if abs(z) < 1 else .6); M = turn('y', r.uniform(0, 360)) @ turn('x', r.uniform(-25, 25)); P.box((x, w * .16, z), (w, w * .5, w * .7), CLAY * r.uniform(.85, 1.1) if i % 3 else rgb('b9ad95') * r.uniform(.85, 1.), M, rough=w * .08, seed=i)
    for i in range(4): x = side * r.uniform(xb, L / 2); P.pole([(x - .5, .06, r.uniform(.4, 1.2)), (x + .5, .10, r.uniform(.4, 1.2))], .014, BAMBOO * .8, 5)
    return P
def gatewreck():
    """the fort's gate, smashed off its posts"""
    P = Piece('gate_wreck'); r = R_(31)
    for s, a, h in ((-1, 4, 3.3), (1, -9, 2.4)): P.box((s * 1.9, h / 2 - .3, 0), (.34, h + .6, .34), WOOD * .8, turn('z', a), rough=.012, seed=s + 5); [grain(P, (s * 1.9 - .1, .2, .17), (s * 1.9, h, .17), .34, (0, 0, 1), r, 3)]; stone(P, (s * 1.9, .05, .1), .8, .4, r)
    P.beam((-1.95, 3.12, .05), (1.62, .10, .95), .30, .32, WOOD * .75, rough=.012)
    M = turn('x', -78) @ turn('y', 4); [stone(P, (x, .12, 2.42), .6, .5, r) for x in (-.6, .1, .8)]
    for i in range(6): x = -1.0 + i * .30; P.box(M @ np.array([x, .0, 0]) + [.0, .33, 1.45], (.285, 2.3 * (1 - .35 * (i in (3, 4))), .06), WOOD * r.uniform(.75, .95), M, rough=.006, seed=i)
    for y in (-.75, .1, .8): P.box(M @ np.array([-.3, y, .05]) + [.0, .33, 1.45], (1.75, .12, .07), IRON, M)
    return P
def banner(name, seed, torn=.5):
    """a tall war banner, torn, with the ronin's own crest that Ganzo now wears"""
    P = Piece(name); r = R_(seed); P.pole([(0, -.5, 0), (.02, 2.2, 0), (.07, 4.3, .02)], .035, BAMBOO * .75, 7); P.pole([(.05, 4.12, .02), (.78, 4.10, .03)], .02, BAMBOO * .75, 6); nx, ny = 26, 90; S, T = np.meshgrid(np.linspace(0, 1, nx), np.linspace(0, 1, ny), indexing='ij'); L = 2.7; w = .70; ph = r.uniform(0, 6); z = .02 + .16 * T * np.sin(T * 5.5 + S * 2.2 + ph) + .04 * np.sin(S * 7 + T * 3); x = .05 + S * w - .10 * T * S; y = 4.08 - T * L + .03 * np.sin(S * 3); p = np.stack([x, y, z], -1); I = np.arange(S.size).reshape(S.shape); a, b, c, d = I[:-1, :-1].ravel(), I[1:, :-1].ravel(), I[1:, 1:].ravel(), I[:-1, 1:].ravel(); F = np.r_[np.c_[a, c, b], np.c_[a, d, c]]; m = p.reshape(-1, 3)[F].mean(1); u, t = (m[:, 0] - .05) / w, (4.08 - m[:, 1]) / L; keep = (t < .84 - .16 * torn * noise(np.c_[u, u * 0, u * 0], 13., seed) - .30 * torn * np.abs(np.sin(u * 7.5 + seed)) * (.35 + u) - .05 * np.abs(np.sin(u * 41))) & ~(np.hypot(u - .75, (t - .55) * 2.6) < .10 * torn * 2.0); F = F[keep]; v = p.reshape(-1, 3); q = noise(v, 3., seed)
    base = rgb('7a3428') * (1 + .10 * q - .22 * T.reshape(-1))[:, None]; dx, dy = (S.reshape(-1) - .5) * w, (T.reshape(-1) - .20) * L; n = normals(v, F); P.solid(np.vstack([v, v - n * .008]), np.vstack([F, F[:, ::-1] + len(v)]), np.clip(np.vstack([base, base * .85]), 0, 1), ink=np.vstack([n, -n]), wet=0)
    # crest: a ring with a crescent and a bar, on both sides of the cloth
    def on(X, Y, side): s, tt = X / w + .5, Y / L + .20; f = lambda A: np.stack([np.interp(tt, T[0], [np.interp(s_, S[:, 0], A[:, j]) for j in range(ny)]) for s_, tt in zip(np.atleast_1d(s), np.atleast_1d(tt))]); return np.stack([f(p[..., 0]), f(p[..., 1]), f(p[..., 2]) + side * .012], -1)
    for side in (1, -1):
        for rad, a0, a1, wd in ((.24, 0, 6.29, .030), (.13, .7, 5.0, .055)): th = np.linspace(a0, a1, 33); P.solid(*ribbon(on(-np.sin(th) * rad, np.cos(th) * rad, side).reshape(-1, 3), np.array([0, 0, side * 1.]), wd), rgb('cbb98d'), wet=0)
        P.solid(*ribbon(on(np.zeros(3), np.array([.03, .10, .19]), side).reshape(-1, 3), np.array([0, 0, side * 1.]), .045), rgb('cbb98d'), wet=0)
    return P
def swords():
    """the swords of beaten men, stuck in the ground"""
    P = Piece('swords'); r = R_(33)
    for x, z, a, b, L in ((0, 0, 8, -6, .62), (.55, .25, -14, 5, .55), (-.50, .30, 18, 10, .58), (.18, .65, -6, -16, .40)):
        M = turn('z', a) @ turn('x', b); at = np.array([x, 0, z]); q = lambda *v: M @ np.array(v, float) + at; P.beam(q(0, -.2, 0), q(0.02, L, 0), .035, .012, rgb('9a9a98'), up=tuple(M @ [0, 0, 1.])); P.line([q(-.004, .0, .009), q(.012, L, .009)], .6, M @ [0, 0, 1.], taper=False, tone=.2); lathe(P, q(.02, L, 0), [(0, 0), (.045, 0), (.045, .012), (0, .012)], IRON, 12, M); P.pole([q(.02, L + .01, 0), q(.03, L + .27, 0)], .017, rgb('3b3430'), 7); [P.line([q(.012, L + .03 + i * .045, .017), q(.035, L + .06 + i * .045, .017)], .7, M @ [0, 0, 1.]) for i in range(5)]
    return P
def clubs():
    """a rack with Ganzo's spare clubs"""
    P = Piece('clubs'); r = R_(34)
    for x in (-.95, .95): P.box((x, .55, 0), (.12, 1.7, .14), WOOD, rough=.006)
    for y in (.45, 1.15): P.beam((-1.15, y, 0), (1.15, y, 0), .09, .10, WOOD, rough=.006)
    for x, k in ((-.6, 0), (-.1, 1), (.45, 2)):
        a, b = np.array([x, .0, .42]), np.array([x + .04, 1.62, -.02]); d = unit(b - a); P.pole([a, a + (b - a) * .3, a + (b - a) * .62, a + (b - a) * .64, b], [.075, .078, .058, .034, .030], [IRON, IRON, IRON * .9, rgb('3b3028'), rgb('3b3028')], 8, soft=False)
        for t in np.linspace(.05, .56, 7):
            for q in range(4): an = q * np.pi / 2 + .785 * (int(t * 13) % 2); s = unit(np.cross(d, [0, 0, 1.])); c = np.cross(d, s); m = a + (b - a) * t + (s * np.cos(an) + c * np.sin(an)) * .075; lathe(P, m, [(0, 0), (.018, 0), (.004, .028), (0, .03)], IRON * 1.25, 5, np.stack([c, s * np.cos(an) + c * np.sin(an), np.cross(c, s * np.cos(an) + c * np.sin(an))], 1))
    return P
def fire():
    P = Piece('campfire'); r = R_(35); [stone(P, (np.cos(a) * .55, .04, np.sin(a) * .55), .30, .24, r) for a in np.linspace(0, 2 * np.pi, 10)[:-1]]; lathe(P, (0, .0, 0), [(.48, .0), (.30, .05), (0, .07)], rgb('3c3834'), 14, wet=0)
    for a in np.linspace(0, 2 * np.pi, 6)[:-1]: P.pole([(np.cos(a) * .50, .03, np.sin(a) * .50), (np.cos(a + .3) * .05, .30, np.sin(a + .3) * .05)], .045, rgb('352c26'), 6, soft=False)
    for i in range(9): a, q = r.uniform(0, 6.28), r.uniform(0, .22); P.solid(*boxmesh((np.cos(a) * q, .08, np.sin(a) * q), (.06, .04, .05)), rgb('c8641f') * r.uniform(.7, 1.1), soft=False, kind='glow')
    return P
ALL = dict(gate=gate, lantern=lantern, well=well, fence=fence, fence_b=lambda: fence('fence_b', seed=8, broken=True), bales=bales, jars=jars, tub=tub, woodpile=wood, rice_rack=rack, cart=cart, bench=bench, baskets=baskets, tools=tools, washing=washing, jizo=jizo, signpost=signpost,
    fort_a=lambda: fort('fort_a', 2, 5.0, 2.8, .60, 1), fort_b=lambda: fort('fort_b', 9, 3.8, 2.8, .42, -1), gate_wreck=gatewreck, banner_a=lambda: banner('banner_a', 3, .5), banner_b=lambda: banner('banner_b', 8, .95), swords=swords, clubs=clubs, campfire=fire)
if __name__ == '__main__':
    for n, f in ALL.items():
        if len(sys.argv) > 1 and n not in sys.argv[1:]: continue
        p = f(); save(Path(__file__).parent / f'out/{n}.glb', p); lo, hi = p.bounds(); print(n, p.tris(), lo.round(1), hi.round(1))
