"""Armor 3, one cut in two skins. Heron: white, feathers, slate-blue ink. Thorn: black, and a family crest pulled apart into thorns.
Fit: long, wrapped and uneven. A cloth hood like a warrior monk's, wide trousers and rope sandals under it.

    python heron.py          both
    python heron.py thorn    one of them
"""
from bare import *
C_ = np.pi * .17
HY = [1.36, 1.41, 1.445, 1.475, 1.505, 1.54, 1.58, 1.63, 1.69]
HOODW = PI(HY, [.212, .188, .134, .093, .080, .079, .084, .0920, .094]); HOODD = PI(HY, [.158, .148, .128, .110, .100, .100, .106, .112, .112]); HOODZ = PI(HY, [-.006, -.004, .000, .006, .011, .012, .010, .006, .004])

def solid(p):          # the coat's upper part
    m = mirror(p); y = p[..., 1]; t = (m - E.astype(f32)) @ U.astype(f32); up = (m - S.astype(f32)) @ D.astype(f32)
    d = smin(trunk(m) - .0170 - .006 * ss(1.18, 1.05, y), arm(m) - .0140 - .014 * ss(-.10, .10, t), .034); return d
def hoodsolid(p):          # low and close: it follows the skull and the knot of hair, is drawn in at the neck and falls on the shoulders
    y = p[..., 1]; yc = np.clip(y, 1.36, 1.69); d = tube(p, HOODW(yc).astype(f32), HOODD(yc).astype(f32), HOODZ(yc).astype(f32))
    skull = smin(ell(p, (0, 1.669, .005), (.0945, .0995, .1165)), ell(p, (0, 1.672, -.098), (.049, .045, .046)), .035); d = smin(np.maximum(d, y - 1.675), skull, .022)
    d = smin(d, cap(mirror(p), (0, 1.722, .100), (.050, 1.700, .080), .017, .012), .022)                                       # the folded edge over his brow
    d = smin(d, solid(p) - .0215, .030); a = np.arctan2(p[..., 0], p[..., 2]); k = ss(1.500, 1.455, y); d = d - .0050 * np.exp(-(p[..., 0] / .0042) ** 2) * ss(1.655, 1.690, y) * ss(.115, .080, p[..., 2]); return d - .0060 * k * (np.abs(np.sin(a * 5.5 + 2.2 * np.sin(a * 2))) ** .7 - .5) - .0022 * ss(1.50, 1.56, y) * np.sin((y + .55 * p[..., 2]) * 120 + 2 * np.sin(a))
OW = PI([1.40, 1.500, 1.530, 1.565, 1.605, 1.645, 1.675, 1.698, 1.75], [-.04, .004, .034, .054, .063, .062, .050, .012, -.03])
def hole(p): return np.maximum(np.abs(p[..., 0]) - OW(np.clip(p[..., 1], 1.40, 1.75)).astype(f32), .012 - p[..., 2])
def cowl(p): a = np.arctan2(p[..., 0], p[..., 2]); return 1.412 - .026 * np.cos(a * 2) - .012 * np.cos(a) + .010 * np.sin(a * 3 + .8)      # its lower edge
def hoodw(v): h = ss(1.470, 1.560, v[:, 1] + .10 * np.maximum(v[:, 2], 0)); w = weights(v); w = {k: q * (1 - h) for k, q in w.items()}; w['head'] = w.get('head', 0) + h * .92; w['neck'] = w.get('neck', 0) + h * .08; return w

def points(a, tips, wide, steep):          # a hem made of long points: [(angle, height)]
    o = np.full(a.shape, 9., f32)
    for a0, tip in tips: d = np.abs((a - a0 + np.pi) % (2 * np.pi) - np.pi); o = np.minimum(o, tip + steep * (d / wide) ** 1.35 * wide)
    return o
TW = PI([.36, .55, .75, .92, 1.03, 1.12], [.292, .276, .244, .204, .172, .158]); TD = PI([.36, .55, .75, .92, 1.03, 1.12], [.236, .220, .194, .162, .134, .122])
def flare(p, more=0.):
    y = p[..., 1]; yc = np.clip(y, .36, 1.12); a = np.arctan2(p[..., 0] / 1.32, p[..., 2]); return tube(p, (TW(yc) + more).astype(f32), (TD(yc) + more).astype(f32), -.012) - .0055 * np.sin(a * 11 + y * 5) * ss(1.0, .80, y), a
LONG = [(-.80, .64), (-1.28, .53), (-1.78, .46), (-2.28, .41), (-2.76, .385), (np.pi, .44), (2.70, .50), (2.22, .56), (1.72, .62), (1.24, .69), (.80, .77)]
SHORT = [(-.98, .80), (-1.52, .74), (-2.05, .70), (-2.55, .665), (np.pi, .64), (2.55, .69), (2.05, .735), (1.50, .78), (.98, .835)]
def tails(tips, more, wide, steep, open_):
    def cut_(p):
        d, a = flare(p, more); y = p[..., 1]; hem = points(a, tips, wide, steep); return np.maximum.reduce([(hem - y) * .55, y - 1.085, (open_ - np.abs(a)) * .16])
    return (lambda p: flare(p, more)[0]), cut_

def make(style):
    dark = style == 'thorn'
    COLS = dict(BARE, coat3='2a2b30', lin='191a1e', under3='3b3d45', trou='232429', belt3='4b4e58', plate='1b1c20', edge3='9aa0ab', inkA='b9bfca', inkB='6d727e', cord3='7f8592', wrap3='34363d', dim='101115') if dark else \
        dict(BARE, coat3='e6e0d2', lin='77808d', under3='9aa3ad', trou='b9b4a8', belt3='4c5d73', plate='cfcabd', edge3='5a6c84', inkA='33455f', inkB='7f8fa3', cord3='4c5d73', wrap3='d8d1c0', dim='4a525e')
    start(COLS, ['coat3', 'lin', 'under3', 'trou', 'belt3', 'wrap3', 'dim'])
    CW = weights
    # trousers, shins
    tr = baggy('trou', [(.36, .010), (.42, .030), (.50, .036), (.62, .036), (.78, .030), (.92, .018), (1.05, .008)]); sh = shinwraps('wrap3', 'cord3')
    # long tails in two layers, longer on his right
    for tips, more, wide, steep, open_, nm in ((LONG, .0, .30, .62, .50, 'a'), (SHORT, .016, .29, .60, .62, 'b')):
        f, c = tails(tips, more, wide, steep, open_)
        cloth('softtail' + nm, f, c, .0062, (-.34, .36, -.27), (.34, 1.10, .25), .0040, 20000 if nm == 'a' else 14000, 'coat3', tail_weights)
        p_ = parts[-1]; v = p_['v'].astype(f32); a = np.arctan2(v[:, 0] / 1.32, v[:, 2]); near = v[:, 1] - points(a, tips, wide, steep); out = np.einsum('ij,ij->i', p_['n'], v * [1, 0, 1]) > 0; p_['near'] = near; p_['quill'] = np.min([np.abs((a - a0 + np.pi) % (2 * np.pi) - np.pi) for a0, _ in tips], 0) * .22; p_['outside'] = out
    # the coat
    WRS = lambda p: (mirror(p) - E.astype(f32)) @ U.astype(f32)
    def cut(p): x = np.abs(p[..., 0]); arm_ = np.where(x > .20, 1., 0.); return np.maximum(np.maximum(WRS(p) - .062 - .022 * np.sin(np.arctan2(p[..., 2], x - .30)), (1.060 - p[..., 1]) * (1 - arm_) - 9 * arm_), p[..., 1] - 1.475)
    folds = lambda p: solid(p) - .0032 * np.sin(WRS(p) * 75 + 2.2 * np.sin(np.arctan2(p[..., 2], np.abs(p[..., 0]) - .25) * 2)) * ss(-.16, -.05, WRS(p)) * (np.abs(p[..., 0]) > .19)
    cloth('softcoat', folds, cut, .0080, (-.42, 1.03, -.20), (.42, 1.49, .20), .0035, 24000, 'coat3', CW)
    line = lambda y: np.interp(y, [1.05, 1.15, 1.28, 1.38, 1.46], [-.094, -.082, -.030, .018, .044])
    band = lambda p: np.maximum.reduce([np.abs(solid(p) + .001) - .0065, np.abs(p[..., 0] - line(p[..., 1])) - .0135, .02 - p[..., 2], 1.06 - p[..., 1], p[..., 1] - 1.46]).astype(f32)
    v, F = mc(band, (-.13, 1.05, .04), (.10, 1.47, .20), .0028, 4000); add('softband', v, F, 'edge3', CW)
    # inner sleeve and slim armoured forearm
    cloth('sleeveinner', lambda p: arm(mirror(p)) - .0075, lambda p: np.maximum(np.maximum(WRS(p) - .205, -.03 - WRS(p)), .2 - np.abs(p[..., 0])), .006, (-.42, .90, -.09), (.42, 1.24, .09), .0032, 8000, 'under3', CW)
    def slats(p, cords=False):
        m = mirror(p); q = m - E.astype(f32); t = q @ U.astype(f32); a = np.arctan2(q @ FO.astype(f32), q[..., 2]) - 1.05; d = arm(m) - .0135; k = np.clip(np.round(a / .50), -2, 2); e = np.abs(a - k * .50) * .046 - .0098
        if cords: return np.maximum(np.abs(d - .003) - .0030, np.minimum(np.abs(t - .068), np.abs(t - .168)) - .0045).astype(f32)
        point = np.abs(t - .118 - .006 * np.abs(k)) - .076 + .012 * np.abs(k) + np.maximum(np.abs(a - k * .50) * .046, 0) * .9; return np.maximum.reduce([np.abs(d) - .0034, e, point]).astype(f32)
    v, F = mc(slats, (-.42, .90, -.09), (.42, 1.20, .09), .0025, 11000); add('slats', v, F, 'plate', CW)
    v, F = mc(lambda p: slats(p, True), (-.42, .90, -.09), (.42, 1.20, .09), .0026, 6000); add('slatcord', v, F, 'cord3', CW)
    # shoulder mantle: three rows of feathers, or of thorns
    N = 8 if not dark else 9; HL = np.random.default_rng(11).uniform(.55, 1.15, 40)
    def rows(p, i):
        x, y = p[..., 0], p[..., 1]; r = np.hypot(x * .96, np.minimum(y - 1.520, 0)); ph = np.arctan2(np.abs(x), 1.520 - y); k = np.abs(((ph * N / np.pi * 2 + (.5 if i % 2 else 0)) % 1.) - .5) * 2
        back = ss(.03, -.05, p[..., 2]) * ss(.185, .070, np.abs(x)); n_ = HL[(np.floor(ph * N / np.pi * 2 + (.5 if i % 2 else 0)).astype(int) + 7 * i) % 40]
        rh = [.170, .215, .258][i] - .128 * back + ((.072 * n_ * (1 - k ** 1.55) - .016) if not dark else (.056 * (1 - k) ** 1.25 - .012)); return r, rh, k
    for i in (2, 1, 0):
        lift = .0085 + .0065 * (2 - i)
        cloth('softmantle%d' % i, lambda p, l=lift: solid(p) - l, lambda p, i=i: np.maximum(rows(p, i)[0] - rows(p, i)[1], p[..., 1] - 1.485), .0058, (-.34, 1.18, -.20), (.34, 1.50, .20), .0032 if not dark else .0027, 13000 if not dark else 17000, 'coat3', CW)
        p_ = parts[-1]; v = p_['v'].astype(f32); r, rh, k = rows(v, i); p_['near'] = (rh - r).astype(float); p_['quill'] = ((1 - k) if not dark else (1 - k)) * 0 + np.abs(1 - k - 1) * .018; p_['outside'] = np.einsum('ij,ij->i', p_['n'], v - np.array([0, 1.36, 0], f32)) > 0
    # the hood: a long cloth, wrapped and folded
    hoodcut = lambda p: np.maximum(cowl(p) - p[..., 1], -hole(p))
    cloth('softhood', hoodsolid, hoodcut, .0062, (-.25, 1.33, -.23), (.25, 1.80, .19), .0034, 22000, 'coat3', hoodw)
    cloth('softhoodin', lambda p: hoodsolid(p) + .0072, lambda p: np.maximum(cowl(p) + .012 - p[..., 1], -hole(p) + .003), .0040, (-.25, 1.34, -.23), (.25, 1.80, .19), .0040, 11000, 'dim', hoodw)
    rim = lambda p: np.maximum.reduce([np.abs(hoodsolid(p) + .003) - .0070, np.abs(hole(p) - .0075) - .0085, .0 - p[..., 2]]).astype(f32)
    v, F = mc(rim, (-.10, 1.47, -.01), (.10, 1.74, .19), .0028, 8000); add('softrim', v, F, 'lin', hoodw)
    def wraps(p):      # the cloth goes round three times: from the brow round to the back, crossing, and once round the neck
        d = hoodsolid(p); x, y, z = p[..., 0], p[..., 1], p[..., 2]; t1 = y - 1.652 + .34 * (z + .13); t2 = y - 1.628 + .10 * (z + .13); t3 = y - 1.500 - .16 * (z - .01) + .10 * x
        near = ss(.10, -.10, z); l1 = np.maximum(np.abs(d - .0040 + .0012 * np.sin(t1 * 420)) - .0040, np.abs(t1) - .0200 + .0080 * near); l2 = np.maximum(np.maximum(np.abs(d - .0015 + .0012 * np.sin(t2 * 460)) - .0036, np.abs(t2) - .0130 + .0040 * near), z - .02); l3 = np.maximum(np.abs(d - .0030 + .0016 * np.abs(np.sin(t3 * 330))) - .0052, np.abs(t3) - .0125)
        return np.maximum(np.minimum.reduce([l1, l2, l3]), -hole(p) + .010).astype(f32)
    v, F = mc(wraps, (-.14, 1.45, -.20), (.14, 1.82, .19), .0027, 16000); add('softwraps', v, F, 'coat3', hoodw)
    swing = lambda v: (lambda a, b: {'head': 1 - a, 'hair1': a * (1 - b), 'hair2': a * b})(ss(1.645, 1.585, v[:, 1]), ss(1.52, 1.40, v[:, 1]))       # the loose end swings like his hair
    # tied at the back of the skull with a dark cord; two uneven ends fall from the knot, creased where they were folded
    KN = np.array([0, 1.650, -.146])
    crease = lambda f, k: (lambda q: np.array([k * np.sin(q[1] * f), .1, -1.]))
    ribbon('end', [KN + (.010, -.004, -.004), KN + (.022, -.045, -.018), KN + (.016, -.120, -.024), KN + (.030, -.200, -.030), KN + (.020, -.300, -.032)], .066, .0045, 'coat3', swing, crease(27, .50), 26, (.42, .95))
    ribbon('end', [KN + (-.010, -.004, -.004), KN + (-.026, -.040, -.016), KN + (-.034, -.100, -.020), KN + (-.030, -.165, -.024)], .050, .0045, 'coat3', swing, crease(33, -.5), 20, (.48, .95))
    v, F = mc(lambda p: np.minimum.reduce([ell(p, KN + (.022, .006, .001), (.026, .015, .012)), ell(p, KN + (-.022, .002, .001), (.025, .014, .012)), ell(p, KN, (.013, .017, .016))]), (-.06, 1.61, -.18), (.06, 1.69, -.11), .0025, 2600); add('softtie', v, F, 'coat3', hoodw)
    many('tiecord', [lock([KN + (.0165 * np.sin(q), .0175 * np.cos(q) + dy, -.0165 * abs(np.sin(q)) - .003 + .012 * np.cos(q) ** 2) for q in np.linspace(0, 2 * np.pi, 13)], .0036, 1., 26, 6) for dy in (-.005, .004)] + [lock([KN + (0, -.012, -.016), KN + (s_ * .010, -.050, -.026), KN + (s_ * .006, -.050 - ln, -.032)], .0034, .9, 12, 6) for s_, ln in ((1, .050), (-1, .028))], 'lin', swing)
    waist = lambda p: smin(trunk(mirror(p)) - .0230, 9. + 0 * p[..., 0], .001)
    # belt: a broad cloth with a cord round it
    BY = lambda p: p[..., 1] - 1.098 - .022 * p[..., 0]
    def belt(p): t = BY(p); return np.maximum(np.abs(waist(p) - .0065 + .0022 * np.abs(np.sin(t * np.pi / .021))) - .0070, np.abs(t) - .0440).astype(f32)
    v, F = mc(belt, (-.26, 1.03, -.21), (.26, 1.17, .21), .0030, 9000); add('belt', v, F, 'belt3', belt_weights)
    rope = lambda p: (np.sqrt((waist(p) - .0165) ** 2 + (BY(p) - .004) ** 2) - .0062 - .0012 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 60 + BY(p) * 400)).astype(f32)
    v, F = mc(rope, (-.26, 1.06, -.21), (.26, 1.14, .21), .0026, 9000); add('rope', v, F, 'cord3', belt_weights)
    b = np.array([-.060, 1.100, 0.]); b[2] = march(lambda q: solid(q), np.array([[b[0], b[1], 0.]]), np.array([[0, 0, 1.]]), .3, .018)[0, 2]
    many('knot', [lock([b + [-.012, .010, 0], b + [.016, .004, .012], b + [.004, -.014, .010], b + [-.016, -.002, .008]], .0062, .9, 14, 7), lock([b, b + [.010, -.050, .012], b + [.006, -.105, .010]], .0052, .9, 10, 7), lock([b, b + [-.016, -.045, .012], b + [-.026, -.085, .008]], .0052, .9, 10, 7)], 'cord3', one('hips'))
    # two thin locks of his hair fall out of the hood
    L = [lock([(s * .058, 1.625, .070), (s * .064, 1.560, .100), (s * (.060 + .004 * j), 1.480, .142), (s * (.056 + .010 * j), 1.405 - .02 * j, .152), (s * (.050 + .012 * j), 1.345 - .025 * j, .142)], .0052 - .0010 * j, .6, 16, 6) for s in (1, -1) for j in (0, 1)]
    many('lock', L, 'hair', lambda v: (lambda k: {'head': 1 - k, 'hairfL': k * (v[:, 0] > 0), 'hairfR': k * (v[:, 0] <= 0)})(ss(1.61, 1.53, v[:, 1])))
    # ---- colour and drawing ----
    dye('soft', .09 if not dark else .06, .22 if not dark else .10, .60)
    STAIN['coat3'] = '9aa0ab' if dark else '4a5f80'
    for p_ in parts:
        if p_['name'] == 'end': v = p_['v'].astype(float); low = v[:, 1].min(); stain(p_, low + .030 + .016 * np.sin(v[:, 0] * 260) - v[:, 1], .012)
    for p_ in parts:
        if 'near' in p_:       # feathers dipped in slate ink, with a quill; thorns with a thin silver edge
            n_, q, v = p_['near'], p_['quill'], p_['v'].astype(float); tail_ = p_['name'].startswith('softtail'); fr = noise(v * np.array([1, .14, 1]), 330., 2)
            if dark: wet = np.maximum(.0062 - n_, np.where(n_ < .085 if tail_ else n_ < .022, .0012 - q, -1.))
            else: wet = np.maximum((.046 if tail_ else .0170 * np.maximum(0, 1 - q / .013)) * (1 + .9 * fr) + (.030 * np.maximum(0, 1 - q / .022) if tail_ else 0) - n_, np.where(n_ < (.150 if tail_ else .060), (.0016 if tail_ else .0011) - q, -1.))
            stain(p_, np.where(p_['outside'], wet, -.02), .006 if dark or not tail_ else .012)
    pj = around(lambda p: trunk(mirror(p)) - .0170 - .006 * ss(1.18, 1.05, p[..., 1]), R=.17, z0=0., r0=.34)
    tail_pj = lambda more: (lambda uy, off: (lambda th: march(lambda p: flare(p, more)[0], np.stack([0 * th, uy[:, 1], 0 * th - .012], 1), np.stack([np.sin(th) * 1.32, 0 * th, np.cos(th)], 1) / np.linalg.norm(np.stack([np.sin(th) * 1.32, 0 * th, np.cos(th)], 1), axis=1)[:, None], .42, off))(uy[:, 0] / .20))
    if dark:
        sigil(pj, tail_pj)
        for s in (1, -1): shape('cd_sigil', unary_union([thorn([(.110, 1.15 * .05), (.220, .85 * .05), (.360, 1.05 * .05)], .0095, .3, [(.30, 1, .030), (.30, -1, .030), (.52, 1, .022), (.52, -1, .022)]), thorn([(.170, 1.75 * .05), (.260, 1.55 * .05), (.350, 1.75 * .05)], .0065, .3, [(.4, 1, .020)])]), 'inkA', on_limb(s, HIP, K, tr), weights, .0034, .008, limb_axis(s, HIP, K))
    else: bird(pj, tail_pj)
    FL = [([(.160, 1.150), (.128, 1.190), (.100, 1.255)], 1.), ([(.215, 1.275), (.170, 1.245), (.130, 1.250)], .9), ([(C_ - .10, 1.150), (C_ - .085, 1.200), (C_ - .060, 1.260)], .9)]
    ink('cd_fold', FL + mirror2(FL), .0036, 'inkline' if not dark else 'dim', pj, CW, .0030)
    ins = lambda p: np.minimum.reduce([np.maximum(solid(p) - .004, np.maximum(cut(p), 1.07 - p[..., 1])), np.maximum(tr(p) - .004, np.maximum(p[..., 1] - 1.05, .37 - p[..., 1])), np.maximum(sh(p) - .004, np.maximum(p[..., 1] - .43, .02 - p[..., 1])), np.maximum(arm(mirror(p)) - .0100, np.maximum(WRS(p) - .200, .2 - np.abs(p[..., 0]))), np.maximum(hoodsolid(p), 1.45 - p[..., 1])])
    skin(ins, where=lambda c: c[:, 1] < 1.40)
    save(style)

def birdshape():
    """A heron from above, wings open, neck in an S, legs trailing. It has to read as a plain black shape."""
    rear = np.array([.34, -.940]); left = np.array([.940, .34]); out_ = []
    for s, ln in ((1, 1.), (-1, .94)):
        W0 = np.array([.0, .0]); tip = left * s * .150 * ln - rear * .020; el = left * s * .070 * ln - rear * .036; lead = curve([W0 - rear * .010, el, tip], 40)
        out_.append(tongue(lead, .030, .010, .8))
        for q in np.linspace(.10, 1., 11): b = lead[int(q * 39)]; L = np.interp(q, [.1, .45, .75, 1.], [.052, .058, .080, .074]) * ln; d = rear * np.interp(q, [.1, .6, 1.], [1., .95, .30]) + left * s * np.interp(q, [.1, .6, 1.], [.0, .35, .95]); d /= np.linalg.norm(d); e = b + d * L; m = b + d * L * .5 + rear * .004; out_.append(tongue([b - d * .006, m, e], np.interp(q, [.1, .7, 1.], [.0170, .0155, .0125]), .0022, .55))
    out_ += [tongue([-rear * .040, rear * .010, rear * .066], .034, .010, .5), thorn([-rear * .030, -rear * .060 + left * .012, -rear * .082 - left * .006, -rear * .112 - left * .002], .0120, .30), thorn([-rear * .104 - left * .004, -rear * .122, -rear * .146 + left * .002], .0060, .3),
             thorn([rear * .050 + left * .004, rear * .100 + left * .004, rear * .160 + left * .010], .0046, .3), thorn([rear * .050 - left * .004, rear * .098 - left * .006, rear * .150 - left * .006], .0046, .3)]
    return unary_union(out_)
def bird(pj, tail_pj):
    """The heron between his shoulder blades; reeds on the tails, where it came from."""
    from shapely import transform
    shape('cd_bird', transform(birdshape(), lambda q: np.stack([C_ + q[:, 0] * .96 - .010, 1.226 + q[:, 1] * .80], 1)), 'inkA', pj, belt_weights, .0036, .008)
    c = np.pi * .20; reeds = [thorn([(c + x, y0), (c + x + b * .3, (y0 + y1) / 2), (c + x + b, y1)], w, .25) for x, y0, y1, b, w in ((-.120, .70, 1.000, .034, .0150), (-.088, .69, .930, -.024, .0120), (-.150, .72, .900, -.036, .0110), (.118, .71, .965, -.030, .0140), (.155, .74, .890, .026, .0100))]
    shape('cd_bird', unary_union(reeds), 'inkA', tail_pj(.016), tail_weights, .0036, .008)

def crest():
    """The crest of his house, ring, moon and bar, split down the middle and pushed apart."""
    ring = Point(0, 0).buffer(.0600, 48).difference(Point(0, 0).buffer(.0500, 48)); moon = Point(-.006, 0).buffer(.037, 40).difference(Point(.013, .006).buffer(.0315, 40)); bar = sbox(.006, -.033, .0135, .033); whole = unary_union([ring, moon, bar])
    cut_ = [(-.012, .08), (.006, .040), (-.008, .012), (.009, -.016), (-.006, -.044), (.010, -.08)]; from shapely import transform
    L = whole.intersection(Polygon(cut_ + [(-.09, -.08), (-.09, .08)])); R_ = whole.intersection(Polygon(cut_ + [(.09, -.08), (.09, .08)])); return unary_union([transform(L, lambda q: q + [-.0095, -.004]), transform(R_, lambda q: q + [.0095, .004])])
def both_sides(H, u0, y0, k=1.):
    from shapely import transform
    return unary_union([transform(H, lambda q: np.stack([u0 + q[:, 0] * k, y0 + q[:, 1] * k], 1)), transform(H, lambda q: np.stack([u0 - q[:, 0] * k, y0 + q[:, 1] * k], 1))])
def sigil(pj, tail_pj):
    """Our sign: the broken crest, and out of it long straight thorns, mirrored. Heavy on the spine, hair-thin at the ends. No bulbs, no skulls, no crosses."""
    from shapely import transform
    # the spine grows up out of the crack in the crest; from the spine, thorns go up and out over his shoulder blades
    y0 = 1.158; k = .62; shape('cd_sigil', transform(crest(), lambda q: np.stack([C_ + q[:, 0] * k * 1.12, y0 + q[:, 1] * k], 1)), 'inkA', pj, belt_weights, .0036, .006)
    shape('cd_sigil', thorn([(C_, 1.108), (C_ + .002, 1.220), (C_, 1.368)], .0150, .45), 'inkA', pj, belt_weights, .0036, .007)
    up = unary_union([thorn([(.003, 1.196), (.060, 1.214), (.150, 1.268)], .0150, .22, [(.34, 1, .036), (.58, 1, .026)]), thorn([(.003, 1.232), (.048, 1.262), (.118, 1.338)], .0150, .22, [(.36, 1, .034), (.60, -1, .024)]), thorn([(.003, 1.272), (.030, 1.304), (.066, 1.372)], .0120, .24, [(.42, -1, .026)]), thorn([(.003, 1.312), (.014, 1.336), (.028, 1.376)], .0070, .26)])
    shape('cd_sigil', both_sides(up, C_, 0.), 'inkA', pj, belt_weights, .0034, .007)
    c = np.pi * .20; down = unary_union([thorn([(.004, 1.035), (.034, .960), (.112, .895)], .0120, .25, [(.42, 1, .034), (.62, -1, .026)]), thorn([(.004, .955), (.030, .870), (.098, .790)], .0115, .25, [(.42, 1, .034), (.62, -1, .024)]), thorn([(.004, .870), (.022, .790), (.066, .705)], .0100, .25, [(.45, 1, .028)]), thorn([(.060, 1.030), (.110, .985), (.176, .965)], .0085, .25, [(.45, -1, .024)])])
    shape('cd_sigil', both_sides(down, c, 0.), 'inkA', tail_pj(.016), tail_weights, .0036, .008); shape('cd_sigil', thorn([(c, 1.050), (c + .003, .900), (c, .640)], .0170, .22), 'inkA', tail_pj(.016), tail_weights, .0040, .008)
    for s in (1, -1):
        L = unary_union([thorn([(.090, 1.55 * .05), (.165, 1.25 * .05), (.250, 1.30 * .05)], .0100, .25, [(.32, 1, .028), (.32, -1, .028), (.55, 1, .020)]), thorn([(.130, 2.2 * .05), (.185, 2.0 * .05), (.240, 2.1 * .05)], .0060, .3, [(.45, 1, .018)])]); shape('cd_sigil', L, 'inkA', on_limb(s, S, E, solid), weights, .0034, .007, limb_axis(s, S, E))

if __name__ == '__main__':
    for st in (sys.argv[1:] or ['heron', 'thorn']): make(st)
