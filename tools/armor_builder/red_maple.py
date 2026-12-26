"""Armor 4, Red Maple: his own armor from his best days. Lacing like a tree in autumn: gold at the shoulders, orange, deep red at the hem.
Fit: proud shoulders, narrow waist, a layered skirt. One of the two shoulder guards is the dented one he still wears on his road clothes.

    python red_maple.py [grey]        grey = the plain shape, to judge it before the lacing
"""
from bare import *
GREY = 'grey' in sys.argv[1:]
C_ = np.pi * .17; T = .05
CO = dict(BARE, lacq='26201f', lacq2='1b1716', gold='b8892f', gold2='8e6a28', l0='c6953a', l1='c0752f', l2='b8502a', l3='a93527', l4='86241f', l5='641a1b', cloth4='6e2a24', trou4='2c2524', silk='b08a42', leather='4a2d22', cream='d8c9a4', rope4='b8892f', white4='e8dfc8', fur4='2a2220')
if GREY: CO.update({k: ('8f8f8c' if k not in ('lacq', 'lacq2') else '6f6f6d') for k in CO if k not in BARE})
start(CO, ['cloth4', 'trou4', 'silk', 'leather', 'cream', 'fur4'])
LACE = PI([0, .2, .42, .62, .82, 1.], [0, 1, 2, 3, 4, 5])                       # height along the whole armor -> which leaf colour
def leaf(y): return 'l%d' % int(np.clip(np.round(np.interp(y, [.60, .74, .90, 1.10, 1.28, 1.44], [5, 4.2, 3.4, 2.4, 1.3, 0])), 0, 5))

# ---------- cuirass: a V, broad at the chest, drawn in at the waist ----------
CW_ = PI([1.02, 1.06, 1.12, 1.20, 1.29, 1.37, 1.43, 1.48], [.178, .166, .162, .178, .197, .200, .176, .120]); CD_ = PI([1.02, 1.06, 1.12, 1.20, 1.29, 1.37, 1.43, 1.48], [.146, .136, .130, .138, .146, .142, .124, .098])
def dou(p):
    y = np.clip(p[..., 1], 1.02, 1.48); m = mirror(p); d = tube(p, CW_(y).astype(f32), CD_(y).astype(f32), -.002); return smin(d, trunk(m) - .012, .03)
ARMHOLE = lambda p: cap(mirror(p), S + np.array([-.030, .030, 0]), S + np.array([.050, -.130, 0]), .076, .090)
NECK = lambda p: cap(p, (0, 1.68, .030), (0, 1.462, .006), .098, .094)
def doucut(p, a=0.): return np.maximum.reduce([-ARMHOLE(p) + a, -NECK(p) + a, 1.052 + a - p[..., 1]]).astype(f32)
ROW = .0335
def plates(p):         # rows of small scales, each row overlapping the one below
    y = p[..., 1]; k = ((y - 1.052) / ROW) % 1.; a = np.arctan2(p[..., 0], p[..., 2]); d = dou(p); return np.maximum(np.maximum(d - .0150 + .0046 * k + .0009 * np.cos(a * 92), -d + .004), doucut(p)).astype(f32)
v, F = mc(plates, (-.24, 1.03, -.19), (.24, 1.48, .20), .0032, 26000); add('dou', v, F, 'lacq', belt_weights)
CR = np.array([0., 1.225])                       # the crest of his house stands whole on the back
def doulace(p, i):
    y = p[..., 1]; a = np.arctan2(p[..., 0], p[..., 2]); k0 = 1.052 + ROW * i; u = a * .172; g = (u + 10.) % .0186 - .0093; d = dou(p); f = np.maximum.reduce([np.abs(d - .0148 + .0046 * .45) - .0032, np.abs(g) - .0062, np.abs(y - k0 - ROW * .50) - ROW * .43, doucut(p, .010)])
    return np.maximum(f, np.where(p[..., 2] < 0, .066 - np.hypot(p[..., 0], y - CR[1]), -9.)).astype(f32)
for i in range(12):
    v, F = mc(lambda p: doulace(p, i), (-.24, 1.04, -.19), (.24, 1.47, .20), .0032, 3600); add('doulace', v, F, 'l%d' % [3, 3, 3, 2, 2, 2, 1, 1, 1, 0, 0, 0][i], belt_weights)
rim = lambda p: np.maximum.reduce([np.abs(dou(p) - .010) - .0095, np.minimum.reduce([np.abs(ARMHOLE(p) - .0035) - .0055, np.abs(NECK(p) - .0035) - .0060, np.abs(p[..., 1] - 1.056) - .0050]), -ARMHOLE(p) - .004, -NECK(p) - .004, 1.048 - p[..., 1]]).astype(f32)
v, F = mc(rim, (-.24, 1.03, -.19), (.24, 1.50, .20), .0028, 15000); add('dourim', v, F, 'gold', belt_weights)
# shoulder straps
def strap(p): m = mirror(p); return np.maximum.reduce([np.abs(np.minimum(trunk(m), dou(p)) - .0140) - .0062, np.abs(m[..., 0] - .098 - .10 * (m[..., 1] - 1.42)) - .0230, 1.385 - p[..., 1], p[..., 1] - 1.478 - .5 * (m[..., 0] - .10) * 0, .078 - m[..., 0], np.abs(p[..., 2]) - .115]).astype(f32)
v, F = mc(strap, (-.17, 1.37, -.15), (.17, 1.54, .15), .0028, 6000); add('strap', v, F, 'lacq', belt_weights)

# a stiff collar that guards the throat
AX = lambda p, r: cap(p, (0, 1.66, .022), (0, 1.462, .000), r, r - .002)
def gorget(p, kind='plate'):
    y = p[..., 1]; top = 1.502 - .16 * np.maximum(p[..., 2], 0) + .06 * np.maximum(-p[..., 2], 0); d = AX(p, .0880); a = np.arctan2(p[..., 0], p[..., 2])
    if kind == 'rim': return np.maximum(np.abs(d) - .0068, np.abs(y - top) - .0044).astype(f32)
    s_ = np.minimum(np.abs(d + .0008 * np.cos(a * 40)) - .0044, np.maximum(np.abs(np.minimum(trunk(mirror(p)), dou(p)) - .0165) - .0044, AX(p, .118))); return np.maximum.reduce([s_, -d - .0044, y - top]).astype(f32)
v, F = mc(gorget, (-.15, 1.38, -.15), (.15, 1.54, .17), .0028, 9000); add('gorget', v, F, 'lacq', belt_weights)
v, F = mc(lambda p: gorget(p, 'rim'), (-.12, 1.44, -.12), (.12, 1.54, .14), .0026, 4000); add('gorgetrim', v, F, 'gold', belt_weights)

# ---------- shoulder guards: large, seven rows, standing off the arm ----------
G0 = np.array([.196, 1.462, -.004]); GD = np.array([.62, -.785, 0]); GD /= np.linalg.norm(GD); GO = np.array([-GD[1], GD[0], 0]); LIFT = .066
def sode(p, kind='plate', side=1):
    q = (p * np.array([side, 1, 1], f32) - G0.astype(f32)); t = q @ GD.astype(f32); o = q @ GO.astype(f32); z = q[..., 2]; res = np.full(t.shape, 9., f32); Rr = .122; n = 7
    for i in range(n):
        c = -.046 + i * .0355; lift = (.032, .049, .060, .068, .076, .085, .096)[i]; hw = .086 + .0055 * i; cy = np.hypot(o - (lift - Rr) - (.42, .36, .24, .20, .20, .24, .26)[i] * (t - c), z) - Rr; a = np.arctan2(z, o - (lift - Rr)) * Rr; dent = 0.
        if side > 0: dent = .0058 * np.exp(-((a - .034) ** 2 + (t - .060) ** 2) / .0005)
        if kind == 'plate': d = np.maximum.reduce([np.abs(cy + dent + .0007 * np.cos(a * 640)) - .0046, np.abs(t - c) - .0215, np.abs(a) - hw])
        elif kind == 'rim': d = np.maximum(np.abs(cy) - .0064, np.maximum(np.abs(np.abs(a) - hw) - .0028, np.abs(t - c) - .0215)); d = np.minimum(d, np.maximum.reduce([np.abs(cy) - .0068, np.abs(t - c - .020 * (1 if i == n - 1 else -1)) - .0042, np.abs(a) - hw - .002]) if i in (0, n - 1) else 9.)
        else: g = (a + hw) % .0172 - .0086; d = np.maximum.reduce([np.abs(cy - .0052 + dent) - .0030, np.abs(g) - .0056, np.abs(t - c - .0010) - .0150, np.abs(a) - hw + .006]); d = d if kind == i else np.full(t.shape, 9., f32)
        res = np.minimum(res, d)
    return res.astype(f32)
sw_ = lambda n, s: (lambda v: (lambda k: {n: k, 'chest': 1 - k})(ss(.140, .172, np.abs(v[:, 0]))))
gc = G0 + GD * .065 + GO * .07
for s, n in ((1, 'sode'), (-1, 'sodeR')):
    lo, hi = gc - .21, gc + .21; lo[0], hi[0] = (.09, .44); b0, b1 = np.array([lo[0] if s > 0 else -hi[0], lo[1], lo[2]]), np.array([hi[0] if s > 0 else -lo[0], hi[1], hi[2]])
    v, F = mc(lambda p: sode(p, 'plate', s), b0, b1, .0032, 13000); add('sode4' + n, v, F, 'lacq', sw_(n, s))
    v, F = mc(lambda p: sode(p, 'rim', s), b0, b1, .0028, 7000); add('soderim4' + n, v, F, 'gold', sw_(n, s))
    for i in range(7):
        v, F = mc(lambda p: sode(p, i, s), b0, b1, .0030, 3200); add('sodelace4' + n, v, F, 'l%d' % min(i * 5 // 6, 5), sw_(n, s))

# ---------- skirt: six hinged plates of five rows, stiff, each on its own bone ----------
SK = {'skFL': (.0, .40, .39), 'skSL': (1.18, .50, .34), 'skBL': (2.52, .52, .37)}                   # middle angle, half width (radians), length
SA = 1.22
def panel(p, name, kind='plate'):
    side = 1 if name.endswith('L') else -1; a0, hw, ln = SK[name[:-1] + 'L']; a0 = .47 if name[2] == 'F' else a0; x = p[..., 0] * side; y, z = p[..., 1], p[..., 2]; top = 1.046; t = top - y; n = 6; pitch = ln / n
    a = np.arctan2(x / SA, z + .002); da = (a - a0 + np.pi) % (2 * np.pi) - np.pi; w = .150 + .150 * t; r = np.hypot(x / SA, z + .002); d0 = (r * np.sqrt(np.sin(a) ** 2 * SA ** 2 + np.cos(a) ** 2) - np.sqrt((np.sin(a) * SA) ** 2 + np.cos(a) ** 2) * w / 1.0 * .93); res = np.full(t.shape, 9., f32); wide = (hw - .02) * (1 + .10 * t / ln)
    for i in range(n):
        c = pitch * (i + .5); cy = d0 - .0032 * (n - i) + .10 * (t - c); arc = np.abs(da) * w * 1.08
        if kind == 'plate': d = np.maximum.reduce([np.abs(cy + .0007 * np.cos(da * w * 640)) - .0045, np.abs(t - c) - pitch * .62, arc - wide * w * 1.08])
        elif kind == 'rim': d = np.maximum.reduce([np.abs(cy) - .0062, np.abs(arc - wide * w * 1.08) - .0026, np.abs(t - c) - pitch * .62]); d = np.minimum(d, np.maximum.reduce([np.abs(cy) - .0066, np.abs(t - c - pitch * .60) - .0045, arc - wide * w * 1.08 - .002]) if i == n - 1 else 9.)
        else:
            if kind != i: continue
            g = (da * w * 1.08 + 10.) % .0190 - .0095; d = np.maximum.reduce([np.abs(cy - .0050) - .0030, np.abs(g) - .0062, np.abs(t - c - .001) - pitch * .40, arc - wide * w * 1.08 + .007])
        res = np.minimum(res, d)
    return res.astype(f32)
for name in ('skFL', 'skSL', 'skBL', 'skFR', 'skSR', 'skBR'):
    s = 1 if name.endswith('L') else -1; lo, hi = np.array([-.02, .62, -.27]), np.array([.30, 1.06, .27])
    if s < 0: lo[0], hi[0] = -hi[0], -lo[0]
    if name[2] == 'F': lo[2] = -.02
    if name[2] == 'B': hi[2] = .02
    v, F = mc(lambda p: panel(p, name), lo, hi, .0034, 7500); add('skirt', v, F, 'lacq', one(name))
    v, F = mc(lambda p: panel(p, name, 'rim'), lo, hi, .0030, 4500); add('skirtrim', v, F, 'gold', one(name))
    for i in range(6): v, F = mc(lambda p: panel(p, name, i), lo, hi, .0032, 1900); add('skirtlace', v, F, 'l%d' % [2, 3, 3, 4, 5, 5][i], one(name))
waist = lambda p: smin(trunk(mirror(p)) - .0215, 9. + 0 * p[..., 0], .001)
v, F = mc(lambda p: np.maximum(np.abs(dou(p) - .0180 + .0024 * np.abs(np.sin((p[..., 1] - 1.05) * np.pi / .015))) - .0080, np.abs(p[..., 1] - 1.066 - .02 * p[..., 0]) - .0230).astype(f32), (-.24, 1.02, -.20), (.24, 1.12, .20), .0028, 11000); add('sash4', v, F, 'silk', belt_weights)

# ---------- under it: robe sleeves, trousers, armoured forearms and shins ----------
WRS = lambda p: (mirror(p) - E.astype(f32)) @ U.astype(f32)
sl = lambda p: smin(trunk(mirror(p)) - .0085, arm(mirror(p)) - .0150 - .010 * ss(-.10, .04, WRS(p)) + .0036 * np.sin(WRS(p) * 85 + 2 * np.sin(np.arctan2(p[..., 2], np.abs(p[..., 0]) - .25) * 2)), .03)
cloth('softrobe', sl, lambda p: np.maximum.reduce([WRS(p) - .050 - 9 * (np.abs(p[..., 0]) < .2), 1.04 - p[..., 1] - 9 * (np.abs(p[..., 0]) > .2), -cap(p, (0, 1.66, .016), (0, 1.462, -.004), .072, .070)]), .007, (-.42, 1.02, -.18), (.42, 1.54, .18), .0036, 16000, 'cloth4')
band = lambda p: np.maximum.reduce([np.abs(cap(p, (0, 1.66, .016), (0, 1.462, -.004), .072, .070) - .006) - .0065, 1.435 - p[..., 1] + .2 * np.maximum(p[..., 2], 0), p[..., 1] - 1.520 + .30 * np.maximum(p[..., 2] + .02, 0), p[..., 2] - .075]).astype(f32)
v, F = mc(band, (-.11, 1.40, -.11), (.11, 1.54, .10), .0027, 3500); add('softcollar', v, F, 'cloth4', belt_weights)
tr = baggy('trou4', [(.36, .012), (.42, .026), (.50, .040), (.62, .040), (.78, .028), (.92, .010), (1.05, .002)])
def kote(p, kind='plate'):
    m = mirror(p); q = m - E.astype(f32); t = q @ U.astype(f32); a = np.arctan2(q @ FO.astype(f32), q[..., 2]) - 1.05; d = arm(m) - .0125
    if kind == 'cloth': return np.maximum.reduce([np.abs(arm(m) - .0060) - .0048, -.004 - t, t - .206]).astype(f32)
    if kind == 'rim': return np.maximum(np.abs(d - .003) - .0042, np.minimum(np.abs(t - .030), np.abs(t - .196)) - .0048).astype(f32)
    k = np.clip(np.round(a / .42), -3, 3); return np.maximum.reduce([np.abs(d - .0016 * np.cos((a - k * .42) * 7)) - .0040, np.abs(a - k * .42) * .046 - .0086, np.abs(t - .113) - .080]).astype(f32)
for k_, nm, mt, tr_, h_ in (('cloth', 'sleevekote', 'leather', 8000, .0030), ('plate', 'kote', 'lacq', 12000, .0025), ('rim', 'koterim', 'gold', 6000, .0026)):
    v, F = mc(lambda p: np.maximum(kote(p, k_), .2 - np.abs(p[..., 0])), (-.42, .90, -.09), (.42, 1.22, .09), h_, tr_); add(nm, v, F, mt, weights)
# plates on the back of the hands
def tekko(p, kind='plate'):      # three small plates over the back of the hand, from the wrist to the knuckles
    m = mirror(p); q = m - H.astype(f32); t = q @ U.astype(f32); o = q @ FO.astype(f32); z = q[..., 2]; w = np.interp(t, [-.012, .010, .045, .074], [.0235, .0290, .0325, .0230]); k = np.clip(np.floor((t + .012) / .0290), 0, 2); u = (t + .012) / .0290 - k
    d = np.sqrt((np.maximum(np.abs(t - .032) - .030, 0)) ** 2 + (z * .95) ** 2 + (o + .022) ** 2) - .0500 - .0030 * u; e = np.maximum.reduce([np.abs(z) - w, -.012 - t, t - .075, -o]) * .8
    if kind == 'rim': return np.maximum(np.abs(d) - .0046, np.abs(e + .0012) - .0022).astype(f32)
    return np.maximum(np.abs(d) - .0032, e).astype(f32)
for k_, nm, mt, tr_ in (('plate', 'tekko', 'lacq', 4000), ('rim', 'tekkorim', 'gold2', 3500)):
    v, F = mc(lambda p: np.maximum(tekko(p, k_), .2 - np.abs(p[..., 0])), (-.46, .80, -.07), (.46, .98, .07), .0022, tr_); add(nm, v, F, mt, lambda v: {'handL': (v[:, 0] > 0) * 1., 'handR': (v[:, 0] <= 0) * 1.})
sh = shinwraps('trou4')
import footwear; footwear.maple_boots('lacq', ('l3', 'l3', 'l2', 'l1'), 'gold', 'fur4', 'leather')
def suneate(p, kind='plate'):
    m = mirror(p); y = p[..., 1]; a = np.arctan2(m[..., 0] - .150 - .05 * (.35 - y), m[..., 2] + .004) - .22; d = leg(m) - .0205; top = .455 + .030 * np.cos(np.clip(a, -1.4, 1.4) * 1.1)
    if kind == 'rim': return np.maximum(np.abs(d) - .0062, np.minimum.reduce([np.maximum(np.abs(y - top) - .0042, np.abs(a) - 1.30), np.maximum(np.abs(y - .125) - .0042, np.abs(a) - 1.30)])).astype(f32)
    if kind == 'cord': return np.maximum(np.abs(leg(m) - .0185) - .0042, np.minimum(np.abs(y - .385), np.abs(y - .175)) - .0060).astype(f32)
    k = np.clip(np.round(a / .52), -2, 2); return np.maximum.reduce([np.abs(d - .0020 * np.cos((a - k * .52) * 6)) - .0042, np.abs(a - k * .52) * .058 - .0135, y - top, .125 - y]).astype(f32)
for k_, nm, mt, tr_ in (('plate', 'suneate', 'lacq', 12000), ('rim', 'suneaterim', 'gold', 5000), ('cord', 'suncord', 'l3', 4500)):
    v, F = mc(lambda p: suneate(p, k_), (-.27, .10, -.14), (.27, .52, .14), .0027, tr_); add(nm, v, F, mt, weights)

# ---------- helmet with a maple branch, and a neck guard of four rows ----------
def bowl(p, kind='bowl'):
    y, z = p[..., 1], p[..., 2]; a = np.arctan2(p[..., 0], z + .005); d = ell(p, (0, 1.680, -.006), (.1060, .1170, .1290)); edge_ = 1.683 - .006 * np.cos(a)
    if kind == 'bowl': return np.maximum(np.maximum(d, -d - .0065), edge_ - y).astype(f32)
    if kind == 'ribs': r = np.abs(((a / (2 * np.pi) * 16) % 1.) - .5) * 2; return np.maximum.reduce([np.abs(d - .0012) - .0036, (1 - r) * .19 * np.hypot(p[..., 0], z + .005) - .0024, edge_ - y, y - 1.789]).astype(f32)
    if kind == 'rim': return np.maximum(np.abs(d - .0015) - .0065, np.abs(y - edge_ - .003) - .0062).astype(f32)
    if kind == 'top': return np.maximum(np.minimum(np.maximum(np.hypot(p[..., 0], z + .004) - .024, np.abs(y - 1.797) - .0042), np.maximum(np.abs(np.hypot(p[..., 0], z + .004) - .013) - .0045, np.abs(y - 1.804) - .0050)), -9).astype(f32)
    if kind == 'peak': f = ell(p, (0, 1.690, .004), (.1120, .125, .148)); return np.maximum.reduce([np.abs(f + .46 * (1.690 - y)) - .0040, np.abs(y - 1.681 - .010 * np.cos(np.clip(a * 1.3, -1.5, 1.5))) - .0135 - .007 * np.cos(np.clip(a * 1.2, -1.5, 1.5)), np.abs(a) - .92]).astype(f32)
hw_ = one('head')
for k_, nm, mt, tr_ in (('bowl', 'bowl', 'lacq', 9000), ('ribs', 'ribs', 'lacq2', 8000), ('rim', 'helmrim', 'gold', 5000), ('top', 'helmtop', 'gold', 1500), ('peak', 'peak', 'lacq', 3000)):
    v, F = mc(lambda p: bowl(p, k_), (-.16, 1.62, -.18), (.16, 1.82, .20), .0027, tr_); add(nm + '@helmet', v, F, mt, hw_)
def shikoro(p, kind='plate'):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; a = np.arctan2(x, z + .010); res = np.full(y.shape, 9., f32); n = 4; open_ = 1.12
    for i in range(n):
        c = 1.668 - .0300 * i; w = .112 + .0135 * i + .28 * (c - y); r = np.hypot(x, (z + .010) * .90); cy = r - w; lim = (open_ - np.abs(a)) * w
        if kind == 'plate': d = np.maximum.reduce([np.abs(cy + .0006 * np.cos(a * 80)) - .0043, np.abs(y - c + .006) - .0205, lim])
        elif kind == 'rim': d = np.maximum.reduce([np.abs(cy) - .0062, np.minimum(np.abs(lim) - .0028, 9.) if i < n - 1 else np.minimum(np.abs(lim) - .0028, np.abs(y - c + .025) - .0042), np.abs(y - c + .006) - .0215, lim - .003])
        else:
            if kind != i: continue
            g = (a * w + 10.) % .0180 - .0090; d = np.maximum.reduce([np.abs(cy - .0048) - .0028, np.abs(g) - .0058, np.abs(y - c + .008) - .0130, lim + .006])
        res = np.minimum(res, d)
    return res.astype(f32)
nk = lambda v: (lambda k: {'head': 1 - k, 'neck': k})(.30 * ss(1.62, 1.54, v[:, 1]))
v, F = mc(shikoro, (-.20, 1.52, -.23), (.20, 1.69, .10), .0030, 11000); add('shikoro@helmet', v, F, 'lacq', nk)
v, F = mc(lambda p: shikoro(p, 'rim'), (-.20, 1.51, -.23), (.20, 1.69, .10), .0028, 6000); add('shikororim@helmet', v, F, 'gold', nk)
for i in range(4): v, F = mc(lambda p: shikoro(p, i), (-.20, 1.52, -.23), (.20, 1.69, .10), .0028, 3000); add('shikorolace@helmet', v, F, 'l%d' % [0, 1, 1, 2][i], nk)
def fuki(p):           # the ends of the neck guard are turned back beside the brow, lined with red
    m = mirror(p); q = m - np.array([.108, 1.676, .062], f32); n_ = np.array([.62, .05, .78]); n_ /= np.linalg.norm(n_); u_ = np.array([.78, 0, -.62]); w_ = q @ n_.astype(f32); u = q @ u_.astype(f32); y = q[..., 1]; return np.maximum(np.abs(w_ - .9 * u * u * 3) - .0040, rbox(np.stack([u, y, 0 * u], -1), (.018, -.006, 0), (.030, .036, .1), .012)).astype(f32)
v, F = mc(fuki, (-.18, 1.60, .0), (.18, 1.74, .14), .0026, 4500); add('fuki@helmet', v, F, 'l3', hw_)
ff = lambda p: np.maximum(np.abs(fuki(p) + .0005) - .0028, 0 * p[..., 0] - 9).astype(f32)
def maple(cx, cy, r, turn, tips=7):      # a maple leaf as a flat shape
    o = []
    for i, (an, ln) in enumerate(((0, 1.), (.72, .92), (-.72, .92), (1.38, .72), (-1.38, .72), (2.02, .42), (-2.02, .42))):
        for k, l in ((-.27, .47), (-.135, .72), (0, 1.), (.135, .72), (.27, .47)): o.append((an + k * 1.15, ln * l))
    o = sorted(o, key=lambda q: q[0]); pts = [(cx + r * l * np.sin(a + turn), cy + r * l * np.cos(a + turn)) for a, l in o]; return Polygon(pts).buffer(0).union(tongue([(cx, cy), (cx - r * .55 * np.sin(turn), cy - r * .55 * np.cos(turn))], r * .10, r * .05))
def plate_from(shape_, z0, thick, mat, name, tilt=.30, bend=1.6, wf=hw_):
    """A flat shape cut from gilded metal, standing upright in front of the helmet."""
    tri_v = []; tri_f = []
    for q in getattr(shape_, 'geoms', [shape_]):
        from shapely import constrained_delaunay_triangles
        q = q.simplify(.0004); T_ = [np.array(t.exterior.coords)[:3] for t in constrained_delaunay_triangles(q).geoms]; bd = np.array(q.exterior.coords)
        P3 = lambda u, w: np.stack([u[:, 0], u[:, 1], z0 + tilt * (u[:, 1] - 1.71) - bend * u[:, 0] ** 2 + w], 1)
        for t in T_:
            e1, e2 = t[1] - t[0], t[2] - t[0]
            if e1[0] * e2[1] - e1[1] * e2[0] < 0: t = t[::-1]
            for w, o in ((thick / 2, 1), (-thick / 2, -1)): k = len(tri_v) * 3; tri_v.append(P3(t[::o], np.full(3, w)))
        ccw = np.sum((bd[1:, 0] - bd[:-1, 0]) * (bd[1:, 1] + bd[:-1, 1])) < 0; bd = bd if ccw else bd[::-1]
        for a, b in zip(bd[:-1], bd[1:]): A, B = P3(np.array([a, b]), np.array([thick / 2] * 2)), P3(np.array([a, b]), np.array([-thick / 2] * 2)); tri_v += [np.array([A[0], B[0], A[1]]), np.array([A[1], B[0], B[1]])]
    V = np.vstack(tri_v); F_ = np.arange(len(V)).reshape(-1, 3); add(name, V, F_, mat, wf)
branch = []
for s in (1, -1):
    k = 1. if s > 0 else .92; branch += [thorn([(s * .004, 1.708), (s * .050, 1.746), (s * .092 * k, 1.812), (s * .104 * k, 1.925)], .0200, .10), maple(s * .108 * k, 1.946, .050, s * .16), maple(s * .056, 1.826, .038, s * -.42), maple(s * .120 * k, 1.860, .036, s * .95), thorn([(s * .058, 1.756), (s * .060, 1.792), (s * .056, 1.826)], .0090, .3)]
branch += [maple(0, 1.752, .050, .0), thorn([(.0, 1.700), (.0, 1.730), (.0, 1.770)], .012, .3)]
plate_from(unary_union(branch), .137, .0056, 'gold', 'crestleaf@helmet', -.42, 1.4)      # it sweeps back over the bowl, so his fists pass in front of it when the sword is overhead
v, F = mc(lambda p: rbox(p, (0, 1.712, .128), (.022, .020, .014), .005), (-.03, 1.68, .10), (.03, 1.74, .16), .0024, 600); add('crestfoot@helmet', v, F, 'gold2', hw_)
# chin cord
many('chincord@helmet', [lock([(s * .098, 1.650, .030), (s * .080, 1.590, .062), (s * .045, 1.540, .098), (s * .006, 1.520, .108)], .0046, .9, 16, 7) for s in (1, -1)] + [lock([(.0, 1.522, .110), (s * .010, 1.490, .126), (s * .016, 1.455, .136)], .0044, .9, 8, 6) for s in (1, -1)], 'l1', one('head'))

if __name__ == '__main__':
    # the whole crest, gilded, on the back; a great knot of red cord above it
    pjb = around(lambda p: dou(p) - .0135, R=.17, z0=0., r0=.36); c0 = np.array([C_, CR[1]]); ring = Point(*c0).buffer(.0600, 48).difference(Point(*c0).buffer(.0500, 48)); moon = Point(c0[0] - .006, c0[1]).buffer(.037, 40).difference(Point(c0[0] + .013, c0[1] + .006).buffer(.0315, 40)); bar = sbox(c0[0] + .006, c0[1] - .033, c0[0] + .0135, c0[1] + .033)
    disc = lambda p: np.maximum.reduce([np.abs(dou(p) - .0130) - .0050, np.hypot(p[..., 0], p[..., 1] - CR[1]) - .0665, p[..., 2]]).astype(f32); v, F = mc(disc, (-.08, 1.14, -.20), (.08, 1.31, -.08), .0028, 2600); add('disc', v, F, 'lacq2', belt_weights)
    edge_ = lambda p: np.maximum.reduce([np.abs(dou(p) - .0150) - .0058, np.abs(np.hypot(p[..., 0], p[..., 1] - CR[1]) - .0665) - .0030, p[..., 2]]).astype(f32); v, F = mc(edge_, (-.08, 1.14, -.20), (.08, 1.31, -.08), .0026, 2400); add('discrim', v, F, 'gold', belt_weights)
    from shapely import affinity; shape('cd_mon', affinity.rotate(unary_union([ring, moon, bar]), 45, origin=tuple(c0))      # a moon that leans, so nobody reads letters in it
        , 'gold', around(lambda p: dou(p) - .0180, R=.17, z0=0., r0=.36), belt_weights, .0022, .007)
    B = np.array([0, 1.372, 0.]); B[2] = -float(np.interp(1.372, [1.30, 1.45], [.166, .140])); one_ = one('chest'); L = [lock([B + [s * .006, 0, -.004], B + [s * .040, .026, -.012], B + [s * .066, .004, -.010], B + [s * .038, -.014, -.010], B + [s * .004, -.002, -.006]], .0068, .8, 22, 7) for s in (1, -1)]
    L += [lock([B + [s * .004, -.004, -.006], B + [s * .018, -.030, -.012], B + [s * .030, -.062, -.012]], .0066, .8, 12, 7) for s in (1, -1)]; many('knot4', L, 'l3', one_); many('tassel', [lock([B + [s * .030, -.058, -.012], B + [s * .034, -.080, -.014], B + [s * .036, -.108, -.012]], .0120, .6, 9, 8) for s in (1, -1)], 'l3', one_)
    # maple leaves on sleeves and trousers, as if the wind had left them there
    q_ = np.random.default_rng(8)
    for s in (1, -1):
        for t, a, r in ((.150, 1.5, .020), (.205, 2.4, .015), (.225, .7, .017), (.185, 3.0, .012)): shape('cd_leaf', maple(t, a * T, r, q_.uniform(0, 6)), 'silk', on_limb(s, S, E, sl), weights, .0034, .006, limb_axis(s, S, E))
        for t, a, r in ((.335, .9, .020), (.300, 2.2, .017), (.375, 1.9, .021), (.390, -.2, .016), (.350, 3.0, .018), (.260, 1.5, .013)): shape('cd_leaf', maple(t, a * T, r, q_.uniform(0, 6)), 'gold2', on_limb(s, HIP, K, tr), weights, .0034, .006, limb_axis(s, HIP, K))
    ins = lambda p: np.minimum.reduce([np.maximum(sl(p), np.maximum(WRS(p) - .045 - 9 * (np.abs(p[..., 0]) < .2), -cap(p, (0, 1.66, .016), (0, 1.462, -.004), .072, .070))), np.maximum(tr(p) - .006, np.maximum(p[..., 1] - 1.05, .37 - p[..., 1])), np.maximum(leg(mirror(p)) - .02, np.maximum(p[..., 1] - .43, .02 - p[..., 1])), np.maximum(arm(mirror(p)) - .010, np.maximum(WRS(p) - .200, .2 - np.abs(p[..., 0])))])
    dye('soft', .08, .10, .5); dye('sash4', .08)
    skin(ins, where=lambda c: c[:, 1] > .9)
    save('red_maple_grey' if GREY else 'red_maple')
