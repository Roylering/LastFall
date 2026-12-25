"""Armor 5, Moon Bear: a hunter's winter clothes. The hide of a bear on his shoulders, its white moon across his back; straw round his hips and feet.
Fit: heavy on top, thick and soft everywhere. The widest shoulders without any metal."""
from bare import *
C_ = np.pi * .17; T = .05
start(dict(BARE, fur='2d2725', furb='453a34', moon='ece5d3', moonb='d5cbb3', straw='a69469', straw2='bcab80', strawd='6f6041', coat6='46503f', trou6='3f3a33', wrap6='978670', cord6='b5a272', claw='d8cba6', dim6='1f1b1a', pad6='2e362c'), ['fur', 'furb', 'moon', 'moonb', 'straw', 'straw2', 'strawd', 'coat6', 'trou6', 'wrap6', 'cord6', 'dim6'])
STAIN['straw'] = '7b6a45'; STAIN['fur'] = 'd5cbb3'; rg = np.random.default_rng(21)
WRS = lambda p: (mirror(p) - E.astype(f32)) @ U.astype(f32)
# ---------- a thick coat to the elbow ----------
base = loose([(1.02, .172), (1.10, .164), (1.22, .176), (1.34, .188), (1.41, .186), (1.450, .163), (1.482, .122), (1.51, .088), (1.53, .078)], [(1.02, .138), (1.10, .128), (1.22, .131), (1.34, .131), (1.41, .121), (1.450, .108), (1.482, .094), (1.51, .080), (1.53, .076)], .069, .066, .074, .19)
neck = lambda p: cap(p, (0, 1.66, .016), (0, 1.455, .004), .072, .072)
cut = lambda p: np.maximum.reduce([WRS(p) - .062 - 9 * (np.abs(p[..., 0]) < .2), 1.03 - p[..., 1] - 9 * (np.abs(p[..., 0]) > .2), -neck(p)])
cloth('softcoat', lambda p: base(p) + .0036 * np.abs(np.sin(WRS(p) * 55)) ** 3 * ss(-.10, -.04, WRS(p)) * (np.abs(p[..., 0]) > .2), cut, .010, (-.44, 1.02, -.19), (.44, 1.54, .19), .0036, 17000, 'coat6')
fold_ = lambda y: np.interp(y, [1.05, 1.15, 1.28, 1.38, 1.46], [-.094, -.082, -.030, .018, .046])
v, F = mc(lambda p: np.maximum.reduce([np.abs(base(p) - .001) - .0070, np.abs(p[..., 0] - fold_(p[..., 1])) - .0165, .02 - p[..., 2], 1.04 - p[..., 1], p[..., 1] - 1.47]).astype(f32), (-.13, 1.03, .04), (.10, 1.48, .20), .0028, 4000); add('softband', v, F, 'pad6', weights)
tr = baggy('trou6', [(.30, .012), (.36, .030), (.46, .046), (.62, .044), (.78, .030), (.92, .012), (1.05, .002)], .30)

# ---------- the hide ----------
def over(p): return np.minimum(base(p), solid0(p))
solid0 = lambda p: smin(trunk(mirror(p)) - .016, arm(mirror(p)) - .018, .05)
def fursolid(p):         # thick, in heavy clumps, highest behind his neck
    y = p[..., 1]; x = p[..., 0]; z = p[..., 2]; d = smin(base(p), solid0(p), .02) - .0260 - .012 * ss(.0, -.10, z) * ss(1.36, 1.46, y); d = smin(d, ell(p, (0, 1.492, -.080), (.120, .034, .040)), .040)
    a = np.arctan2(x, z + .02); return d - .0050 * np.sin(a * 17 + 3 * np.sin(y * 31)) * np.sin(y * 78 + 2.2 * np.sin(a * 5)) * .8
def furreach(p):         # how far inside the edge of the hide; the edge is ragged
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; r = np.hypot(x * .92, np.minimum(y - 1.520, 0)); ph = np.arctan2(x, 1.520 - y); b = ss(.05, -.05, z); side = ss(.10, .22, np.abs(x))
    R_ = (1 - side) * ((1 - b) * .150 + b * .305) + side * .262; return R_ + .014 * np.abs(np.sin(ph * 9 + b)) + .008 * np.sin(ph * 23) - r
neck2 = lambda p: cap(p, (0, 1.70, .050), (0, 1.462, .020), .104, .092)
cloth('softfur', fursolid, lambda p: np.maximum(-furreach(p), -neck2(p)), .022, (-.42, 1.18, -.24), (.42, 1.57, .22), .0042, 22000, 'fur', weights); hide = parts[-1]
MOON = lambda x, y: np.maximum(np.hypot(x / 1.16, y - 1.480) - .166, .150 - np.hypot(x / 1.16, y - 1.540))           # < 0 inside the pale crescent
v = hide['v'].astype(float); n = hide['n'].astype(float); out_ = np.einsum('ij,ij->i', n, v - np.array([0, 1.36, 0])) > 0
hide['moon'] = 1
# tufts: rows of locks that lie down along the hide
def tufts(pts, nrm, L, w, curl=.35):
    o = []
    for c, m_, l, w_ in zip(pts, nrm, L, w):
        g = np.array([0, -1., 0]) + np.array([np.sign(c[0]) * min(abs(c[0]) * 2.2, .5), 0, 0]) + rg.normal(0, .14, 3); t = g - m_ * (g @ m_); t /= max(np.linalg.norm(t), 1e-6); o.append(lock([c - t * l * .15 - m_ * .004, c + t * l * .40 + m_ * .010, c + t * l + m_ * (.004 + curl * .012)], w_, .55, 6, 5))
    return o
F_ = hide['F']; tri = v[F_]; ar = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1); ok = out_[F_].all(1); pr = ar * ok; pr /= pr.sum(); cand = rg.choice(len(F_), 9000, p=pr); C3 = tri[cand].mean(1); N3 = n[F_[cand]].mean(1); N3 /= np.linalg.norm(N3, axis=1)[:, None]
keep = []; 
for i in range(len(C3)):
    if all(np.linalg.norm(C3[i] - C3[j]) > .0185 for j in keep[-1500:]): keep.append(i)
C3, N3 = C3[keep], N3[keep]; inm = (MOON(C3[:, 0], C3[:, 1] - .012) < .004) & (C3[:, 2] < -.02); pick = rg.uniform(0, 1, len(C3)); back_ = C3[:, 2] < -.02; over_moon = back_ & ~inm & ((MOON(C3[:, 0], C3[:, 1] - .030) < 0) | (MOON(C3[:, 0], C3[:, 1] - .048) < 0)); C3, N3, inm, pick = [q[~over_moon] for q in (C3, N3, inm, pick)]
print('tufts', len(C3), 'in the moon', inm.sum())
for sel, mat in ((~inm & (pick < .64), 'fur'), (~inm & (pick >= .64), 'furb'), (inm & False, 'moon')):
    if sel.any(): many('softtuft', tufts(C3[sel], N3[sel], rg.uniform(.040, .066, sel.sum()), rg.uniform(.0085, .0125, sel.sum()) * (1.25 if 'moon' in mat else 1.)), mat, weights)
dye('softfur', .10); stain(hide, np.where(v[:, 2] < -.02, -MOON(v[:, 0], v[:, 1]) + .010 * noise(v * np.array([1, .16, 1]), 210., 4), -.02), .005)
# the forepaws hang over his chest and are tied there with a cord
def paw(p, s):
    q = p * np.array([s, 1, 1], f32); d = 9.
    P_ = [(.118, 1.425, .114), (.094, 1.365, .143), (.064, 1.305, .151), (.056, 1.262, .150)]; R_ = [.033, .026, .023, .026]
    d = np.minimum.reduce([cap(q, P_[i], P_[i + 1], R_[i], R_[i + 1]) for i in range(3)]); return d - .0030 * np.sin(q[..., 1] * 130 + 5 * np.sin(q[..., 0] * 90))
for s in (1, -1):
    lo, hi = np.array([-.01, 1.16, .04]), np.array([.17, 1.48, .25]); 
    if s < 0: lo[0], hi[0] = -.17, .01
    v, F = mc(lambda p: np.maximum(paw(p, s), -base(p) - .004).astype(f32), lo, hi, .0034, 3500); add('softpaw', v, F, 'fur', belt_weights)
    many('claw', [lock([(s * (.056 + dx), 1.246, .164), (s * (.056 + dx * 1.25), 1.231, .174), (s * (.056 + dx * 1.3), 1.213, .171)], .0052, .9, 7, 6) for dx in (-.021, -.007, .007, .021)], 'claw', one('chest'))
    pc = np.array([[s * x_, y_, 0] for y_ in np.arange(1.285, 1.43, .020) for x_ in (np.interp(y_, [1.262, 1.305, 1.365, 1.43], [.056, .064, .094, .118]) + np.array([-.016, .006, .022]))]); pc[:, 2] = march(lambda q: paw(q, s), pc * [1, 1, 0], np.tile([0, 0, 1.], (len(pc), 1)), .30, 0.)[:, 2]
    pc = pc[(pc[:, 2] > .10) & (pc[:, 2] < .27)]; many('softtuft', tufts(pc, np.tile([s * .15, 0, .99], (len(pc), 1)), rg.uniform(.030, .044, len(pc)), rg.uniform(.0075, .0105, len(pc))), 'furb', belt_weights)
tie = np.array([0, 1.318, .176]); tie[2] = float(march(base, np.array([[0, 1.318, 0.]]), np.array([[0, 0, 1.]]), .3, .020)[0, 2])
many('cord', [lock([(s * .092, 1.342, .160), (s * .064, 1.330, .180), (s * .025, 1.320, .176), (0, 1.318, tie[2])], .0062, .95, 14, 7) for s in (1, -1)] + [lock([tie, tie + [s * .012, -.030, .014], tie + [s * .010, -.075 - .012 * s, .010]], .0056, .95, 10, 7) for s in (1, -1)] + [lock([(s * .104, 1.366, .138), (s * .116, 1.343, .134), (s * .100, 1.322, .154), (s * .070, 1.324, .177), (s * .066, 1.346, .174), (s * .085, 1.366, .160)], .0052, .95, 16, 7) for s in (1, -1)], 'cord6', one('chest'))
v, F = mc(lambda p: ell(p, tie + [0, 0, .004], (.016, .013, .012)), tie - .04, tie + .04, .0026, 700); add('cordknot', v, F, 'cord6', one('chest'))

# his long hair is tied high and falls over the fur
hz = lambda v: (lambda a, b: {'head': 1 - a, 'hair1': a * (1 - b), 'hair2': a * b})(ss(1.700, 1.640, v[:, 1]), ss(1.56, 1.42, v[:, 1]))
KN = np.array([0, 1.690, -.128]); tail_ = []
for q in range(17):
    a = -1 + 2 * q / 16; o = rg.uniform(-.004, .004); ln = rg.uniform(.80, 1.05) * (1 - .22 * a * a); tail_.append(lock([KN + (a * .012, .004, .002), KN + (a * .034, -.004 + o, -.028 - .010 * (1 - a * a)), KN + (a * .056, -.070 * ln, -.054 - .010 * (1 - a * a)), KN + (a * .066 + o, -.180 * ln, -.076 - .008 * (1 - a * a)), KN + (a * .054 + 2 * o, -.300 * ln, -.076)], .0145 - .003 * abs(a), .55, 16, 7))
many('tail6', tail_, 'hair', hz)
v, F = mc(lambda p: np.minimum(ell(p, KN + (0, .004, -.008), (.034, .030, .026)), 9.) + .0014 * np.sin(p[..., 0] * 330 + p[..., 1] * 120), KN - .05, KN + .05, .0026, 1500); add('knot6', v, F, 'hair', one('head'))
v, F = mc(lambda p: np.sqrt((np.hypot(p[..., 0], p[..., 1] - KN[1] + .002) - .024) ** 2 + (p[..., 2] - KN[2] + .024) ** 2) - .0060, KN - .06, KN + .05, .0024, 1200); add('knotcord6', v, F, 'cord6', one('head'))

# ---------- straw: a skirt in two layers, bound with a thick rope ----------
SW = PI([.50, .62, .80, .94, 1.03, 1.10], [.292, .278, .246, .212, .184, .172]); SD_ = PI([.50, .62, .80, .94, 1.03, 1.10], [.232, .222, .198, .172, .150, .138])
def straw(p, more=0.):
    y = p[..., 1]; yc = np.clip(y, .50, 1.10); a = np.arctan2(p[..., 0] / 1.28, p[..., 2] + .008); k = a * 58 + 1.4 * np.sin(a * 9 + y * 9); return tube(p, (SW(yc) + more).astype(f32), (SD_(yc) + more).astype(f32), -.008) - .0042 * np.abs(np.sin(k)) - .006 * np.sin(a * 13 + 2.) * ss(1.02, .80, y), a, k
rag = lambda a, sd: .020 * np.abs(np.sin(a * 29 + sd)) + .016 * np.sin(a * 11 + 2 * sd) + .010 * np.sin(a * 47 + sd * 3)
for i, (hem, more, top) in enumerate(((.640, .0, 1.075), (.810, .0200, 1.085))):
    def c(p, hem=hem, more=more, top=top, i=i): d, a, k = straw(p, more); return np.maximum.reduce([(hem + rag(a, i * 2.) - p[..., 1]) * .5, p[..., 1] - top, (.10 + .22 * np.maximum(1.0 - p[..., 1], 0) - np.abs(a)) * .16])
    cloth('softstraw%d' % i, lambda p, m=more: straw(p, m)[0], c, .012, (-.34, .55, -.27), (.34, 1.10, .27), .0040, 24000 if not i else 20000, 'straw', tail_weights); p_ = parts[-1]; v = p_['v'].astype(f32); a, k = straw(v, more)[1:]
    stain(p_, .0040 * (np.abs(np.sin(k)) < .30) * 1. - .0025 + .006 * noise(v * np.array([1, .06, 1]), 420., 7 + i) + .010 * ss(.05, .0, v[:, 1] - hem - .02), .004)
    L = []; L2 = []
    for q in range(120 if not i else 110):
        a0 = rg.uniform(-np.pi, np.pi); y0 = hem + rag(a0, i * 2.) + .030
        if abs(a0) < .20 + .22 * (1 - y0): continue
        d_ = np.array([np.sin(a0) * 1.28, 0, np.cos(a0)]); r0 = march(lambda z: straw(z, more)[0], np.array([[0, y0, -.008]]), (d_ / np.linalg.norm(d_))[None], .42, .0)[0]; ln = rg.uniform(.040, .100); o = d_ / np.linalg.norm(d_); sd = np.array([o[2], 0, -o[0]]) * rg.normal(0, .010)
        (L if q % 3 else L2).append(lock([r0 - o * .004, r0 - [0, ln * .5, 0] + o * .003 + sd * .5, r0 - [0, ln, 0] + o * .002 + sd], .0046, .7, 5, 5))
    many('softstrands', L, 'straw2', tail_weights); many('softstrands', L2, 'strawd', tail_weights)
# the upper half of the straw cape: from under the hide to below the rope, open in front, twined together with two cords
MW = PI([.92, 1.02, 1.12, 1.24, 1.34, 1.42, 1.50], [.262, .246, .226, .196, .190, .176, .140]); MD = PI([.92, 1.02, 1.12, 1.24, 1.34, 1.42, 1.50], [.212, .198, .180, .152, .140, .128, .110])
def cape(p):
    y = p[..., 1]; yc = np.clip(y, .92, 1.50); a = np.arctan2(p[..., 0] / 1.22, p[..., 2] + .008); k = a * 58 + 1.4 * np.sin(a * 9 + y * 9); d = tube(p, MW(yc).astype(f32), MD(yc).astype(f32), -.008); d = np.minimum(d, base.body(p) - .016 - .034 * ss(1.02, 1.05, y) * ss(1.16, 1.12, y)); return d - .0040 * np.abs(np.sin(k)) - .005 * np.sin(a * 13 + 1.) * ss(1.3, 1.0, y), a, k
def capecut(p): d, a, k = cape(p); y = p[..., 1]; armpit = cap(mirror(p), S + np.array([-.010, .0, 0]), S + np.array([.060, -.150, 0]), .070, .084); return np.maximum.reduce([(.945 + rag(a, 5.) - y) * .5, y - 1.400, (1.02 - .20 * ss(1.24, 1.36, y) + .42 * ss(1.24, 1.16, y) - np.abs(a)) * .16, -armpit])
cloth('softcape', lambda p: cape(p)[0], capecut, .011, (-.32, .90, -.25), (.32, 1.42, .25), .0040, 22000, 'straw', belt_weights); p_ = parts[-1]; v = p_['v'].astype(f32); a, k = cape(v)[1:]
stain(p_, np.maximum(.0040 * (np.abs(np.sin(k)) < .30) * 1. - .0025 + .006 * noise(v * np.array([1, .06, 1]), 420., 17), np.maximum(.0045 - np.abs(v[:, 1] - 1.175 - .006 * np.sin(k)), .0045 - np.abs(v[:, 1] - 1.075 - .006 * np.sin(k)))), .004)
L = []
for q in range(110):
    a0 = rg.uniform(1.50, 2 * np.pi - 1.50); y0 = .945 + rag(a0 - 2 * np.pi * (a0 > np.pi), 5.) + .030; o = np.array([np.sin(a0) * 1.22, 0, np.cos(a0)]); o /= np.linalg.norm(o); r0 = march(lambda z: cape(z)[0], np.array([[0, y0, -.008]]), o[None], .42, .0)[0]; ln = rg.uniform(.040, .090); sd = np.array([o[2], 0, -o[0]]) * rg.normal(0, .010); L.append(lock([r0 - o * .004, r0 - [0, ln * .5, 0] + o * .004 + sd * .5, r0 - [0, ln, 0] + o * .004 + sd], .0046, .7, 5, 5))
many('softstrands', L[:75], 'straw2', belt_weights); many('softstrands', L[75:], 'strawd', belt_weights)
RB = lambda p: p[..., 1] - 1.078 - .020 * np.cos(np.arctan2(p[..., 0], p[..., 2]) + .6)
def rope(p, r=.0165, off=.022):
    y = RB(p); a = np.arctan2(p[..., 0], p[..., 2]); q = base.body(p) - off; d = 9.
    for dy, do in ((-.0145, 0.), (.0145, .0)): f = y - dy; ph = np.arctan2(f, q - do); d = np.minimum(d, np.hypot(f, q - do) - r + .0042 * np.abs(np.sin(ph * 1.5 + a * 24.)))
    return d.astype(f32)
v, F = mc(rope, (-.25, 1.00, -.22), (.25, 1.16, .22), .0030, 24000); add('rope6', v, F, 'cord6', belt_weights)
b = np.array([-.088, 1.070, 0.]); b[2] = float(march(base, np.array([[b[0], b[1], 0.]]), np.array([[0, 0, 1.]]), .3, .040)[0, 2])
v, F = mc(lambda p: ell(p, b, (.027, .024, .020)) + .0022 * np.sin(p[..., 0] * 420 + p[..., 1] * 260), b - .045, b + .045, .0026, 1200); add('rope6knot', v, F, 'cord6', one('hips'))
many('rope6end', [lock([b + [s * .008, -.010, .004], b + [s * .022, -.070, .014], b + [s * .020 - .006, -.140 - .020 * s, .020]], .0110, .95, 12, 8) for s in (1, -1)], 'cord6', one('hips'))

# ---------- thick wrapped forearms, straw boots ----------
def wrap(p):
    m = mirror(p); q = m - E.astype(f32); t = q @ U.astype(f32); a = np.arctan2(q @ FO.astype(f32), q[..., 2]); return np.maximum(arm(m) - .0140 - .0060 * ((t / .030 + a / (2 * np.pi)) % 1.) - .006 * ss(.10, .02, t), np.abs(t - .108) - .098).astype(f32)
v, F = mc(lambda p: np.maximum(wrap(p), .2 - np.abs(p[..., 0])), (-.44, .88, -.10), (.44, 1.24, .10), .0030, 13000); add('sleevewrap6', v, F, 'wrap6', weights)
def bind(p):
    m = mirror(p); q = m - E.astype(f32); t = q @ U.astype(f32); a = np.arctan2(q @ FO.astype(f32), q[..., 2]); return np.maximum(np.abs(arm(m) - .0205 - .004 * ss(.10, .02, t)) - .0042, np.minimum.reduce([np.abs(np.abs(((t - .105) / .150)) - np.abs(((a / np.pi + 1) % 1.) - .5)) * .070, np.abs(t - .186), np.abs(t - .026)]) - .0048).astype(f32)
v, F = mc(lambda p: np.maximum(bind(p), .2 - np.abs(p[..., 0])), (-.44, .88, -.10), (.44, 1.24, .10), .0027, 12000); add('sleevebind6', v, F, 'cord6', weights)
def cuff(p): t = WRS(p); return np.maximum(arm(mirror(p)) - .0300 - .004 * np.sin(np.arctan2(p[..., 2], np.abs(p[..., 0]) - .3) * 11), np.abs(t - .006) - .020).astype(f32)
def boots(p):
    y = p[..., 1]; m = mirror(p); a = np.arctan2(m[..., 0] - .150 - .03 * (.35 - y), m[..., 2] + .004); d = bare(p, 0., True) - .0190 - .010 * ss(.20, .34, y); return d - .0040 * np.abs(np.sin(y * np.pi / .024 + .5 * np.sin(a * 2))) - .0016 * np.sin(a * 30)
cloth('softboots', boots, lambda p: np.maximum(p[..., 1] - .345 - .008 * np.sin(np.arctan2(mirror(p)[..., 0] - .15, p[..., 2]) * 14), .005 - p[..., 1]), .014, (-.31, .0, -.17), (.31, .37, .26), .0034, 24000, 'straw'); p_ = parts[-1]; v = p_['v'].astype(float); yy = v[:, 1]
stain(p_, .0035 * (np.abs(np.sin(yy * np.pi / .024)) < .28) - .002 + .005 * noise(v * np.array([1, .5, 1]), 300., 9) + .012 * ss(.050, .0, yy), .004)
bc = lambda p: np.maximum(np.abs(boots(p) - .003) - .0050, np.minimum.reduce([np.abs(p[..., 1] - .300 - .006 * np.sin(p[..., 2] * 40)), np.abs(p[..., 1] - .140 - .35 * np.maximum(p[..., 2] - .03, 0) * 0 + .25 * (p[..., 2] - .03) * (p[..., 2] > .03))]) - .0062).astype(f32)
v, F = mc(bc, (-.31, .04, -.17), (.31, .33, .20), .0030, 9000); add('softbootcord', v, F, 'cord6', weights)
Lb = []
for s in (1, -1):
    for a0 in np.linspace(0, 2 * np.pi, 22, endpoint=False):
        o = np.array([np.sin(a0), 0, np.cos(a0)]); c0 = np.array([.152, .335, .0]); r0 = march(lambda q: boots(q), c0[None], o[None], .16, .0)[0]; ln = rg.uniform(.030, .055); Lb.append(lock([(r0 - [0, .012, 0]) * [s, 1, 1], (r0 + [0, ln * .4, 0] + o * .008) * [s, 1, 1], (r0 + [0, ln, 0] + o * (.020 + rg.uniform(0, .012))) * [s, 1, 1]], .0046, .7, 5, 5))
many('softbootstrands', Lb, 'straw2', weights)

ins = lambda p: np.minimum.reduce([np.maximum(base(p) - .002, cut(p)), np.maximum(tr(p) - .006, np.maximum(p[..., 1] - 1.05, .30 - p[..., 1])), np.maximum(boots(p) - .004, p[..., 1] - .335), np.maximum(arm(mirror(p)) - .014, np.maximum(WRS(p) - .200, .2 - np.abs(p[..., 0])))])
dye('softcoat', .10, .10); dye('softband', .08); dye('softtrou', .10, .20); dye('sleevewrap6', .09)
skin(ins)
save('moon_bear')
