"""Armor 6, Paper Names: a coat of oiled paper, written full of the names of the dead. It stops nothing. He is quicker in it than in anything else.
Fit: light, wide and torn; his right arm is out of the sleeve, so sword arm, chest and the long scar are bare."""
from bare import *
C_ = np.pi * .17; T = .05
start(dict(BARE, paper='cdbb98', paperl='ddd0b2', lin7='7f5227', inkN='1d1714', seal='a8301f', cord7='e2d5b4', trou7='35302c', wrap7='c4b596', crease='85704f'), ['paper', 'paperl', 'lin7', 'trou7', 'wrap7', 'cord7'])
STAIN['paper'] = 'a98d62'; rg = np.random.default_rng(12)
WRS = lambda p: (mirror(p) - E.astype(f32)) @ U.astype(f32)
base = loose([(1.00, .176), (1.10, .166), (1.22, .178), (1.34, .192), (1.41, .190), (1.450, .165), (1.482, .124), (1.51, .090), (1.53, .080)], [(1.00, .142), (1.10, .130), (1.22, .132), (1.34, .131), (1.41, .121), (1.450, .108), (1.482, .094), (1.51, .082), (1.53, .078)], .070, .070, .080, .19)
def crumple(p):          # paper does not fold like cloth: flat faces that meet in sharp edges
    o = 0.
    for k, (ax, f) in enumerate((((.8, .5, .33), 21.), ((-.4, .85, .35), 17.), ((.25, -.6, .76), 25.))): t = p @ np.array(ax, f32) * f + k; o = o + np.abs((t % 1.) - .5)
    return (o - .75) * .0075
solid = lambda p: base(p) + crumple(p)
EF = lambda y: np.interp(y, [1.08, 1.20, 1.32, 1.42, 1.52], [-.200, -.118, -.030, .036, .062]); EB = lambda y: np.interp(y, [1.08, 1.18, 1.30, 1.42, 1.52], [-.175, -.050, .040, .078, .072])
def edge(p): k = ss(-.03, .03, p[..., 2]); return p[..., 0] - (k * EF(p[..., 1]) + (1 - k) * EB(p[..., 1]))            # > 0: covered
neck = lambda p: cap(p, (0, 1.66, .016), (0, 1.455, .010), .076, .078)
top = lambda p: np.maximum.reduce([-edge(p) * .8, -neck(p), WRS(p) - .142 - .012 * np.sin(np.arctan2(p[..., 2], p[..., 0] - .3) * 3) - 9 * (p[..., 0] < .2), 1.050 - p[..., 1] - 9 * (p[..., 0] > .2)])
cloth('softpaper', solid, top, .0050, (-.22, 1.04, -.20), (.46, 1.54, .20), .0034, 20000, 'paper')
band = lambda p: np.maximum.reduce([np.abs(solid(p) - .0010) - .0052, np.abs(edge(p) - .004) - .0135, -neck(p) - .004, 1.055 - p[..., 1], p[..., 0] - .16]).astype(f32)
v, F = mc(band, (-.22, 1.04, -.20), (.18, 1.53, .20), .0028, 7000); add('softedge', v, F, 'paperl', belt_weights)
# ---------- below the belt: long torn strips ----------
TW = PI([.40, .55, .75, .92, 1.03, 1.10], [.272, .258, .232, .200, .176, .164]); TD = PI([.40, .55, .75, .92, 1.03, 1.10], [.216, .204, .184, .158, .140, .130])
def skirt(p, more=0.): y = p[..., 1]; yc = np.clip(y, .40, 1.10); return tube(p, (TW(yc) + more).astype(f32), (TD(yc) + more).astype(f32), -.008) + crumple(p) * 1.2
ang = lambda p: np.arctan2(p[..., 0] / 1.28, p[..., 2] + .008)
SL = [(-2.86, .10, .70), (-2.30, .13, .80), (-1.62, .10, .74), (-1.05, .08, .86), (.95, .10, .82), (1.50, .12, .72), (2.15, .10, .84), (2.72, .09, .68)]      # (where, how it leans, up to what height) the paper is torn
def torn(p):
    a = ang(p); y = p[..., 1]; o = np.full(a.shape, -9., f32)
    for a0, ln, h in SL: d = np.abs((a - a0 - ln * (y - .6) + np.pi) % (2 * np.pi) - np.pi) * .21; o = np.maximum(o, np.maximum(0, (h - y)) * .10 + .0015 * (y < h) - d - 9 * (y > h))
    hem = .520 + .055 * np.sin(a * 2.3 + 1.) + .030 * np.sign(np.sin(a * 5.3 + 1)) * np.abs(np.sin(a * 5.3 + 1)) ** .3 + .008 * np.sin(a * 23); return np.maximum.reduce([o, (hem - y) * .7, y - 1.085, (.34 + .20 * np.maximum(1.0 - y, 0) - np.abs(a)) * .16])
cloth('softskirt', skirt, torn, .0050, (-.32, .42, -.25), (.32, 1.10, .24), .0036, 24000, 'paper', tail_weights)
# the empty right sleeve hangs from the belt
def sleeve7(p):
    q = p - np.array([-.150, 1.02, -.118], f32); y = -q[..., 1]; o_ = np.array([-.78, 0, -.62]); s_ = np.array([.62, 0, -.78]); w = q @ o_.astype(f32) - .018 - .10 * np.clip(y, 0, .4) - .010 * np.sin(y * 34); u = q @ s_.astype(f32); hw = np.interp(y, [-.05, .02, .12, .34], [.045, .058, .074, .086]); return np.maximum.reduce([np.abs(w + .010 * np.cos(u * 60)) - .0060, np.abs(u) - hw, y - .330 - .02 * np.sin(u * 45), -.045 - y]).astype(f32) + crumple(p) * .5
v, F = mc(sleeve7, (-.36, .66, -.34), (-.02, 1.10, .02), .0032, 5000); add('softempty', v, F, 'paper', lambda v: (lambda k: {'hips': 1 - k, 'thighR': k})(.55 * ss(1.0, .75, v[:, 1])))
bulge = lambda p: np.maximum.reduce([np.sqrt((base.body(p) - .012) ** 2 + (p[..., 1] - 1.118 - .010 * np.sin(p[..., 2] * 30)) ** 2) - .020 + .0045 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 26 + p[..., 1] * 60), edge(p) * .6 - .012]).astype(f32)
v, F = mc(bulge, (-.24, 1.07, -.20), (.02, 1.17, .20), .0030, 6000); add('softbunch', v, F, 'paperl', belt_weights)
# ---------- under it ----------
def shorts(p): m = mirror(p); y = p[..., 1]; a = np.arctan2(m[..., 0] - .125, m[..., 2]); return smin(leg(m), trunk(m) + .002, .05) - .0120 - .0030 * np.sin(y * 90 + 2.5 * np.sin(a)) * ss(.62, .50, y)
cloth('softtrousers', shorts, lambda p: np.maximum(p[..., 1] - 1.05, .455 - p[..., 1]), .006, (-.29, .43, -.19), (.29, 1.07, .19), .0040, 15000, 'trou7')
sh = shinwraps('wrap7', 'cord7', .405, .0060)
import footwear; footwear.paper_sandals('cord7', 'paperl', 'paper', .110)
# paper cord round the waist: white, twisted, with two folded slips
BY = lambda p: p[..., 1] - 1.075 - .015 * p[..., 0]
def cordw(p):
    y = BY(p); a = np.arctan2(p[..., 0], p[..., 2]); q = base.body(p) - .017; d = 9.
    for dy in (-.0125, .0125): f = y - dy; ph = np.arctan2(f, q); d = np.minimum(d, np.hypot(f, q) - .0125 + .0032 * np.abs(np.sin(ph * 1.5 + a * 26.)))
    return d.astype(f32)
v, F = mc(cordw, (-.23, 1.02, -.20), (.23, 1.14, .20), .0028, 16000); add('cord7', v, F, 'cord7', belt_weights)
b = np.array([-.078, 1.068, 0.]); b[2] = float(march(base.body, np.array([[b[0], b[1], 0.]]), np.array([[0, 0, 1.]]), .3, .030)[0, 2])
v, F = mc(lambda p: ell(p, b, (.020, .018, .014)), b - .035, b + .035, .0026, 700); add('cordk7', v, F, 'cord7', one('hips'))
many('corde7', [lock([b + [s * .006, -.008, .004], b + [s * .018, -.060, .012], b + [s * .014 - .004, -.120 - .02 * s, .014]], .0070, .95, 12, 7) for s in (1, -1)], 'cord7', one('hips'))
# a strip of paper is wound round his sword wrist
wr = lambda p: np.maximum.reduce([arm(mirror(p)) - .0040 - .0040 * ((WRS(p) / .019 + np.arctan2(p[..., 2], p[..., 0] + .3) / (2 * np.pi)) % 1.), np.abs(WRS(p) - .176) - .030, .2 + p[..., 0]]).astype(f32)
v, F = mc(wr, (-.42, .90, -.08), (-.20, 1.08, .08), .0026, 3500); add('sleevewrist7', v, F, 'paperl', weights)

# ---------- pieces of old letters, glued together, and the writing ----------
dye('soft', .10, .12, .5)
def cells(u, y, w=.098, h=.135): r = np.floor(y / h); c = np.floor((u + r * .037) / w); f = np.sin(r * 127.1 + c * 311.7) * 43758.5; return f - np.floor(f)
for p_ in parts:
    if p_['mat'] == 'paper': v = p_['v'].astype(float); u = np.where(np.abs(v[:, 0]) > .215, v[:, 1] * .8, np.arctan2(v[:, 0], v[:, 2]) * .17); c = cells(u, v[:, 1]); stain(p_, np.where(c > .62, .02, -.02), .012); p_['c'] = (p_['c'][:, :3] * (.93 + .12 * ((c * 7.3) % 1.))[:, None]).astype(f32)
# Real names, the kind farmers and foot soldiers had: Yasuke, Genta, Heihachi ... (names.json, brushed in Yuji Boku, a free font)
from shapely import constrained_delaunay_triangles, affinity
BOOK = json.load(open(Path(__file__).parent / 'names.json', encoding='utf-8')); SIGN = {}
def sign(ch):
    if ch not in SIGN:
        g = Polygon()
        for c in BOOK['signs'][ch]: g = g.symmetric_difference(Polygon(c).buffer(0))
        a, b, c, d = g.bounds; SIGN[ch] = affinity.translate(g, -(a + c) / 2, -.38).simplify(.006)
    return SIGN[ch]
def columns(xs, top, low, size, ok, gap=.35):
    """Columns of names. A sign that would lie over an edge is left out: there the paper is torn."""
    o = []; names = list(BOOK['names']); rg.shuffle(names); k = 0
    for x in xs:
        y = top - rg.uniform(0, size * 1.6); s_ = size * rg.uniform(.88, 1.14); lean = rg.normal(0, .012)
        while y > low:
            dry = rg.uniform(0, 1)
            for ch in names[k % len(names)]:
                q = s_ * rg.uniform(.90, 1.10); xx = x + lean * (top - y) + rg.uniform(-.0015, .0015); cy = y - q * .5
                if cy - q * .5 > low and all(ok(xx + a * q * .5, cy + b_ * q * .5) for a in (-1, 0, 1) for b_ in (-1, 1)):
                    g = affinity.rotate(affinity.scale(sign(ch), q, q, origin=(0, 0)), rg.normal(0, 3.), origin=(0, 0)); g = affinity.translate(g, xx, cy)
                    if dry > .72: g = g.difference(unary_union([LineString([(xx + rg.uniform(-.6, .6) * q, cy + q * .6), (xx + rg.uniform(-.6, .6) * q, cy - q * .6)]).buffer(q * rg.uniform(.012, .035)) for _ in range(6)]))      # a dry brush leaves hairs of paper
                    o.append(g)
                y -= q * 1.02
            y -= s_ * rg.uniform(gap, gap * 2.4); k += 1
    return o
def painted(name, shapes, mat, pj, wf, off, centre=spine_c, g=.010, longest=.026):
    """Many flat shapes on one surface, cut into small pieces that bend with it."""
    V = []
    for q in shapes:
        x0, y0, x1, y1 = q.bounds
        for a in range(int(x0 // g), int(x1 // g) + 1):
            for b_ in range(int(y0 // g), int(y1 // g) + 1):
                c = q.intersection(sbox(a * g, b_ * g, (a + 1) * g, (b_ + 1) * g))
                for r in getattr(c, 'geoms', [c]):
                    if r.geom_type == 'Polygon' and r.area > 4e-8: V += [np.array(t.exterior.coords)[:3] for t in constrained_delaunay_triangles(r).geoms]
    U = np.vstack(V); F = np.arange(len(U)).reshape(-1, 3); W = pj(U, off); F = orient(U, W, F, centre); e = np.max([np.linalg.norm(W[F[:, i]] - W[F[:, j]], axis=1) for i, j in ((0, 1), (1, 2), (2, 0))], 0); add(name, W, F[e < longest], mat, wf)
SEAL = [(C_ - .066, 1.190, .034), (.118, 1.268, .020)]
clear = lambda u, y: any(abs(u - a) < r + .006 and abs(y - b_) < r + .006 for a, b_, r in SEAL)
pj = around(lambda p: smin(base.body(p), 9. + 0 * p[..., 0], .001) + crumple(p), R=.17, z0=0., r0=.36)
def ok_up(u, y):
    if not 1.110 < y < 1.480 or clear(u, y): return False
    P_ = pj(np.array([[u, y]]), 0.)[0]; return edge(P_[None])[0] > .018 and neck(P_[None])[0] > .008 and abs(P_[0]) < ((.112 if P_[2] < 0 else .135) if y > 1.17 else .3)
painted('cd_names', columns(np.arange(23) * .0462, 1.478, 1.112, .0340, ok_up), 'inkN', pj, weights, .0030)
spj = lambda uy, off: march(lambda p: skirt(p), np.stack([0 * uy[:, 0], uy[:, 1], 0 * uy[:, 0] - .008], 1), (lambda th: np.stack([np.sin(th) * 1.28, 0 * th, np.cos(th)], 1) / np.linalg.norm(np.stack([np.sin(th) * 1.28, 0 * th, np.cos(th)], 1), axis=1)[:, None])(uy[:, 0] / .20), .42, off)
def ok_dn(u, y):
    if not .48 < y < 1.032: return False
    P_ = spj(np.array([[u, y]]), 0.)[0]; return torn(P_[None].astype(f32))[0] < -.004
painted('cd_names', columns(np.arange(24) * 2 * np.pi * .20 / 24, 1.030, .50, .0365, ok_dn), 'inkN', spj, tail_weights, .0032)
turned = lambda L, x0, a0, k: [affinity.affine_transform(g_, [0, -1, k, 0, x0, a0]) for g_ in L]      # on the sleeve the columns run down the arm
arm_ = []; low_ = []
for i in range(9):
    a = -3.0 + i * .698
    arm_ += turned(columns([0], 0, -.172, .0340, lambda x, y: (y < -.036 or .2 < a < 2.6)), .086, a * T, T / .078); low_ += turned(columns([0], 0, -.090, .0330, lambda x, y: True), .030, a * T, T / .090)
painted('cd_names', arm_, 'inkN', on_limb(1, S, E, solid), weights, .0034, limb_axis(1, S, E)); painted('cd_names', low_, 'inkN', on_limb(1, E, E + U * .2, solid), weights, .0034, limb_axis(1, E, H))
for u, y, r in SEAL:       # the seal reads "life"; the same sign means "order". Pressed badly and worn
    sq = sbox(u - r, y - r, u + r, y + r).buffer(r * .10); g_ = affinity.translate(affinity.scale(sign('命'), r * 1.72, r * 1.72, origin=(0, 0)), u, y)
    worn = [blob(u + rg.uniform(.45, 1.1) * r, y + rg.uniform(.35, 1.15) * r, rg.uniform(.14, .34) * r, rg.uniform(.12, .30) * r, 60 + k) for k in range(6)]; painted('cd_seal', [q_ for q_ in [sq.difference(g_).difference(unary_union(worn))]], 'seal', pj, belt_weights, .0036)
# sharp creases
cr = [([(u0, y0), (u0 + rg.uniform(-.05, .05), y0 - rg.uniform(.03, .07))], rg.uniform(.6, 1.)) for u0, y0 in zip(rg.uniform(0, 1.06, 60), rg.uniform(.66, 1.02, 60)) if torn((spj(np.array([[u0 * 1.176, y0 - .07]]), 0.)[0])[None].astype(f32))[0] < -.03]; ink('cd_crease', cr, .0026, 'crease', lambda uy, off: spj(uy * [1.176, 1.], off), tail_weights, .0024)
cr = [([(u0, y0), (u0 + rg.uniform(-.05, .05), y0 - rg.uniform(.03, .07))], rg.uniform(.6, 1.)) for u0, y0 in zip(rg.uniform(0, 1.06, 70), rg.uniform(1.13, 1.42, 70)) if edge(pj(np.array([[u0, y0 - .06]]), 0.))[0] > .06 and edge(pj(np.array([[u0, y0]]), 0.))[0] > .06 and abs(pj(np.array([[u0, y0]]), 0.)[0, 0]) < .14]; ink('cd_crease', cr, .0026, 'crease', pj, weights, .0024)

ins = lambda p: np.minimum.reduce([np.maximum(base(p) - .002, top(p) + .006), np.maximum(shorts(p) - .002, np.maximum(p[..., 1] - 1.06, .47 - p[..., 1])), np.maximum(sh(p) - .003, np.maximum(p[..., 1] - .395, .02 - p[..., 1])), wr(p) - .003])
skin(ins); marks([1, 2, 3, 6, 7])
save('paper_names')
