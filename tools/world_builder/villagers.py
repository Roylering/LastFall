"""Four villagers, sculpted and drawn with the ronin's own tools. Each is made of a few solid parts that turn round a joint
hidden under cloth: a base, an upper body, a head, a tool, and for each arm an upper arm, a forearm and a hand. game/world/villager.gd
puts the hands on the tool and works out shoulder, elbow and wrist from there, so they always meet.
Every figure faces +z and stands on y = 0. Metres."""
import json
from wkit import *
from sdf import mirror
import kit, head as H0
from kit import stroke as pen_, blob
from shapely.geometry import Polygon, Point
from scipy.interpolate import PchipInterpolator as PI
def lin(c): return np.clip(c, 0, 1) ** 1.42 * .97
INFO = {}

def cloth(P, f, lo, hi, color, h=.007, tris=2600, kind='cloth', shade=None):
    v, F = mc(f, lo, hi, h, tris); v = v.astype(float); b = noise(v, 16., 1) + .6 * noise(v, 37., 2); c = np.asarray(color, float) * (1 - .07 * ss(.1, .7, b) - .05 * ss(.2, .7, -b))[:, None] if kind == 'cloth' else np.broadcast_to(np.asarray(color, float), (len(v), 3)).copy()
    if shade is not None: c = c * shade(v)[:, None]
    P.solid(v, F, lin(c), wet=1., kind=kind); a = P.s[kind][-1]; a['uv'] = np.stack([np.arctan2(v[:, 0], v[:, 2] + 1e-4) * .17 + .35 * v[:, 0], v[:, 1]], 1) + 2.; return v, F
def onto(f, q, n=10):
    q = np.asarray(q, np.float32).copy(); e = .004
    for _ in range(n): d = f(q); g = unit(np.stack([f(q + np.eye(3, dtype=np.float32)[i] * e) - d for i in range(3)], -1)); q = q - (g * np.clip(d, -.03, .03)[..., None] * .8).astype(np.float32)
    return q.astype(float), g
def folds(P, f, lines, w=1.):
    """brush lines laid on cloth"""
    for L in lines:
        L = np.asarray(L, float); t = np.linspace(0, 1, len(L)); q = CubicSpline(t, L)(np.linspace(0, 1, 11)) if len(L) > 2 else L[0] + (L[1] - L[0]) * np.linspace(0, 1, 9)[:, None]; w_, g = onto(f, q)
        if np.linalg.norm(w_ - q, axis=1).max() < .09: P.line(w_, w, g, lift=.0025)

def hand(P, G0, axis, U, skin, side=1, k=1.):
    """a hand closed round a handle that runs through G0 along axis. U = from wrist to knuckles. Returns the wrist."""
    Z = unit(axis); U = unit(np.asarray(U, float) - Z * (np.asarray(U, float) @ Z)); q_ = np.cross(Z, U) * side; W = np.asarray(G0, float) - U * .092 * k - q_ * .0215 * k; M = np.array([U, q_, Z], np.float32) / k
    def f(p):
        p = ((p - W.astype(np.float32)) @ M.T); G = lambda a, b, c: np.array([a, b, c]); d = rbox(p, G(.048, .004, 0), (.042, .0145, .040), .013); d = smin(d, cap(p, G(0, 0, 0), G(.03, .003, 0), .0245, .025), .02); fg = None
        for c, l, r in ((.0305, 1., .0100), (.0105, 1.07, .0104), (-.0095, 1.02, .0099), (-.0285, .88, .0088)):
            a = [G(.082, .001, c), G(.082 + .032 * l, .011, c * .97), G(.082 + .026 * l, .034, c * .94), G(.076, .0385, c * .92)]; e = np.minimum.reduce([cap(p, a[0], a[1], r * 1.05, r), cap(p, a[1], a[2], r, r * .95), cap(p, a[2], a[3], r * .95, r * .82)]); fg = e if fg is None else smin(fg, e, .0025)
        d = smin(d, fg, .006); return smin(d, np.minimum(cap(p, G(.022, .010, .030), G(.056, .034, .044), .0135, .0112), cap(p, G(.056, .034, .044), G(.090, .047, .026), .0108, .0092)), .007) * k
    c = W + U * .06 * k + q_ * .02 * k; cloth(P, f, c - .11 * k, c + .11 * k, skin, .0036, 1500, 'skin'); return W, U
def palm(P, skin, k=1.):
    """an open right hand, laid on something. x = to the fingertips, y = up, thumb at -z; the origin is where the palm rests"""
    def f(p):
        p = p / k; G = lambda a, b, c: np.array([a, b, c]); d = rbox(p, G(-.004, .017, 0), (.042, .0135, .038), .013); d = smin(d, cap(p, G(-.075, .026, 0), G(-.03, .019, 0), .0245, .024), .02); fg = None
        for c, l, sp in ((-.0290, .94, -.10), (-.0098, 1.05, -.02), (.0098, 1., .05), (.0285, .82, .13)): a = [G(.030, .017, c), G(.030 + .036 * l, .0155, c + .036 * l * sp), G(.030 + .074 * l, .0045, c + .074 * l * sp)]; e = np.minimum(cap(p, a[0], a[1], .0106, .0100), cap(p, a[1], a[2], .0100, .0082)); fg = e if fg is None else smin(fg, e, .003)
        d = smin(d, fg, .007); return smin(d, np.minimum(cap(p, G(-.032, .015, -.028), G(.002, .012, -.056), .0135, .0110), cap(p, G(.002, .012, -.056), G(.034, .004, -.066), .0108, .0088)), .008) * k
    cloth(P, f, np.array([-.13, -.04, -.10]) * k, np.array([.13, .07, .08]) * k, skin, .0034, 1500, 'skin')
def arm(who, a, b, k, skin, cloth_, look, grip='fist'):
    """upper arm and forearm lie along +x from their joint, the elbow bends towards -y; a ball of the same size on both sides fills each joint"""
    out = {}; X = lambda x: np.array([x, 0, 0.]); wr = .0245 * k; box_ = lambda n, r: ((-r, -r, -r), (n + r, r, r)); trim = rgb('c9bfa8') * .85
    U, Fo = Piece('x'), Piece('x')
    if look == 'long':      # a wide sleeve down over the forearm
        r1, r2, r3, sk1 = (.066, .062, .070, .036) if k > .8 else (.042, .046, .054, .023); u = lambda p: cap(p, X(0), X(a), r1, r2) + .003 * np.sin(p[..., 0] * 55 + p[..., 2] * 30) * k; cloth(U, u, *box_(a, .1), cloth_, .0075 * max(k, .8), 1100); f = lambda p: smax(cap(p, X(0), X(b * .74), r2, r3) + .003 * np.sin(p[..., 0] * 60 + p[..., 2] * 40) * k, -cap(p, X(b * .56), X(b * 1.3), sk1 * .95, r3 * 1.02), .005); cloth(Fo, f, *box_(b, .1), cloth_, .0075 * max(k, .8), 1300); cloth(Fo, lambda p: cap(p, X(b * .3), X(b), sk1, wr), *box_(b, .06), skin, .0045, 500, 'skin')
        folds(U, u, [[(a * .45, 0, r1), (a * .8, .02, r1), (a * .98, .03, r2)], [(a * .5, .01, -r1), (a * .85, .02, -r1), (a, .035, -r2)]]); folds(Fo, f, [[(.01, .03, r2), (b * .3, .01, r2), (b * .55, -.02, r3)], [(.01, .03, -r2), (b * .3, .0, -r2), (b * .5, -.03, -r3)]])
    else:                   # sleeves tied up for work: bare from the elbow down
        r1, r2, s0, s1 = (.056, .066, .034, .032) if look == 'tied' else (.070, .074, .046, .043); e = .90 * a; u = lambda p: smax(smax(cap(p, X(0), X(e), r1, r2), p[..., 0] - e, .006), -cap(p, X(a * .62), X(a * 1.3), s0, r2 * 1.02), .005); cloth(U, u, *box_(a, .1), cloth_, .007, 1300); cloth(U, lambda p: cap(p, X(a * .45), X(a), s0, s1), *box_(a, .06), skin, .005, 600, 'skin'); cloth(Fo, lambda p: smin(cap(p, X(0), X(b * .38), s1, s1 * .96), cap(p, X(b * .38), X(b), s1 * .96, wr), .02), *box_(b, .06), skin, .005, 900, 'skin')
        folds(U, u, [[(.02, .02, r1), (a * .4, .0, r1), (a * .8, .025, r2)], [(.03, .01, -r1), (a * .45, .02, -r1), (a * .85, -.01, -r2)]])
        if look == 'tied': v, F = mc(lambda p: smax(np.abs(cap(p, X(0), X(e), r1, r2) - .001) - .0035, np.abs(p[..., 0] - e + .008) - .007, .002), (e - .03, -.08, -.08), (e + .02, .08, .08), .004, 700); U.solid(v.astype(float), F, trim)
    for h, sd in (('r', 1), ('l', -1)):
        H = Piece('x'); out[f'hand_{h}'] = H
        if grip == 'palm' and h == 'r': palm(H, skin, k)
        else: hand(H, (0, 0, 0), (0, 0, 1), (1, 0, 0), skin, sd, k)
    return dict(upper=solidify(U), fore=solidify(Fo), **out)
def limbs(S_r, S_l, a, b, k): return dict(r=dict(s=np.asarray(S_r).tolist(), a=a, b=b, k=k), l=dict(s=np.asarray(S_l).tolist(), a=a, b=b, k=k))
def leaves(P, at, n, r, h, seed):
    """what she has swept together"""
    g = np.random.default_rng(seed)
    for i in range(n):
        q = g.normal(0, .45, 2); d = np.hypot(*q); y = h * max(1 - d, 0) * g.uniform(.55, 1) + .008; M = turn('y', g.uniform(0, 360)) @ turn('x', g.normal(0, 24)) @ turn('z', g.normal(0, 24)) * g.uniform(.7, 1.15); L = np.array([[0, 0, -.045], [.021, .004, -.012], [.017, .004, .018], [0, .0, .045], [-.017, .004, .018], [-.021, .004, -.012]]) @ M.T + [at[0] + q[0] * r, y, at[1] + q[1] * r]; L[:, 1] = np.maximum(L[:, 1], .004); T3 = np.array([[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 5]]); T3 = T3[:, ::-1] if np.cross(L[1] - L[0], L[2] - L[0])[1] < 0 else T3; P.solid(np.r_[L, L - [0, .002, 0]], np.r_[T3, T3[:, ::-1] + 6], rgb(['8a4f2c', 'a5703a', '7a3f2b', '96823f', '6b4a33'][g.integers(5)]) * g.uniform(.85, 1.1), soft=False)

# ---------- heads ----------
def head(P, age, skin, hair, style, scale=1., wide=1., eyes='open', beard=None, sex='m'):
    """origin = the neck joint. age: child, woman, man, old"""
    LINE = rgb(skin) * [.62, .55, .50]; S = rgb(skin); INKC = rgb('17120f')
    def base(p):
        if age in ('woman', 'child'):
            m = mirror(p); r = 1.05 if age == 'child' else 1.; d = ell(p, (0, 1.670, .012), (.0735 * r, .079, .091)); d = smin(d, ell(p, (0, 1.612, .047), (.0600 * r, .072, .0590)), .03); d = smin(d, ell(p, (0, 1.566, .062), (.0330 * r, .030, .0380)), .030); d = smin(d, ell(m, (.036, 1.604, .070), (.026, .022, .022)), .022); d = smin(d, cap(p, (0, 1.622, .1015), (0, 1.6005, .1105), .0040, .0052), .013); d = smin(d, ell(p, (0, 1.5690, .0985), (.0125, .0075, .0060)), .008); e = ell(m, (.0735, 1.615, .006), (.0070, .024, .0150)); return smin(d, e, .006)
        d = H0.head(p)
        if age == 'old': m = mirror(p); d = smax(d, -ell(m, (.058, 1.600, .088), (.018, .024, .020)), .016)
        return d
    nk = lambda p: cap(p, (0, 1.60, 0), (0, 1.415 if age == 'old' else 1.46, -.052 if age == 'old' else -.012), .036 if age == 'child' else .040 if sex == 'f' else .052, .040 if age == 'child' else .044 if sex == 'f' else .056); full = lambda p: smin(base(p), nk(p), .016)
    T = lambda v: (np.asarray(v, float) - [0, 1.50, -.008]) * scale * [wide, 1, 1]
    def put(v, F, c, kind='skin'): P.solid(T(v), F, lin(np.asarray(c, float)), wet=1., kind=kind); P.s[kind][-1]['uv'] = np.zeros((len(v), 2)) + 2.
    v, F = mc(full, (-.10, 1.40 if age == 'old' else 1.455, -.11), (.10, 1.77, .15), .0032, 7000); put(v, F, S)
    AX = np.array([0, 0, .02])
    def face(uy, off):
        th = uy[:, 0] / .1; d = np.stack([np.sin(th), 0 * th, np.cos(th)], 1); o = np.stack([0 * th, uy[:, 1], 0 * th + AX[2]], 1); r = np.full(len(uy), .17)
        for _ in range(60): r -= np.clip(full((o + d * r[:, None]).astype(np.float32)), -.01, .01) * .8
        return o + d * (r + off)[:, None]
    kit.parts.clear(); kit.names[:] = ['head']; kit.idx.clear(); kit.idx['head'] = 0; kit._face = face; D = kit.decal; both = dict(two=True); k = 1.22 if age == 'child' else 1.06 if sex == 'f' else 1.
    sc = lambda pts, cy=1.634, cx=.0305: [(cx + (x - cx) * (1 + (k - 1) * .6), cy + (y - cy) * k) for x, y in pts]
    if eyes == 'narrow': k = .74; eyes = 'open'
    if eyes == 'open':
        E = Polygon(sc([(.0165, 1.6325), (.0215, 1.6362), (.029, 1.6378), (.037, 1.6370), (.0445, 1.6338), (.038, 1.6310), (.030, 1.6298), (.022, 1.6304)])); D('eye', E, 'white', 1, .003, True); D('iris', Point(.0302, 1.6345).buffer(.0060 * max(k, .92)).intersection(E), 'ink', 2, .002, True); D('lid', Polygon(sc([(.0150, 1.6315), (.0205, 1.6354), (.029, 1.6368), (.038, 1.6360), (.0485, 1.6322), (.0405, 1.6388), (.030, 1.6396), (.0205, 1.6380)])), 'ink', 3, .003, True); D('glint', Point(.0282, 1.6362).buffer(.0011 * k), 'white', 4, .002, True)
    elif eyes == 'down': D('lid', Polygon(sc([(.0155, 1.6320), (.022, 1.6300), (.030, 1.6293), (.038, 1.6300), (.0475, 1.6330), (.038, 1.6318), (.030, 1.6312), (.022, 1.6317)])), 'ink', 3, .003, True); D('crease', pen_([(.020, 1.6385), (.030, 1.6400), (.042, 1.6378)], .0009), 'line', 2, .003, True)
    else: D('lid', Polygon(sc([(.0155, 1.6305), (.022, 1.6345), (.030, 1.6358), (.038, 1.6345), (.0475, 1.6300), (.038, 1.6325), (.030, 1.6336), (.022, 1.6325)])), 'ink', 3, .003, True)
    bw = dict(man=1., old=.9, woman=.42, child=.5)[age]; D('brow', Polygon([(.0105, 1.6500), (.0115, 1.6500 + .0055 * bw), (.025, 1.6545 + .0040 * bw), (.041, 1.6555 + .0030 * bw), (.0520, 1.6520), (.040, 1.6540), (.025, 1.6530), (.0150, 1.6495)]), 'hair' if age != 'old' else 'grey', 2, .003, True)
    D('nostril', pen_([(.0035, 1.5925), (.0076, 1.5930)], .0012), 'line', 2, .002, True) if age in ('man', 'old') else D('noseline', pen_([(.0062, 1.6035), (.0070, 1.5985), (.0035, 1.5955)], .0011), 'line', 2, .002); w = dict(man=.019, old=.019, woman=.0125, child=.0115)[age]; up = dict(man=0, old=.0016, woman=.0008, child=.0022)[age]; D('mouth', pen_([(-w, 1.5672 + up), (-w * .4, 1.5664), (w * .4, 1.5664), (w, 1.5672 + up)], .0017), 'ink', 5)
    if sex == 'f': D('lip', blob(0, 1.5648, .0082, .0028, 3), 'lip', 4)
    if age in ('man', 'old'):
        D('fold', pen_([(.0195, 1.5985), (.0262, 1.5890), (.0300, 1.5760)], .0013), 'line', 2, .003, True); D('fore', pen_([(-.026, 1.6765), (0, 1.6780), (.027, 1.6765)], .0012), 'line', 2)
    if age == 'old':
        for pts, w_ in (([(.0500, 1.6350), (.0565, 1.6385)], .0011), ([(.0500, 1.6315), (.0575, 1.6305)], .0011), ([(.0490, 1.6280), (.0560, 1.6235)], .0011), ([(.0175, 1.6265), (.028, 1.6220), (.0400, 1.6245)], .0014), ([(.0305, 1.5760), (.0320, 1.5660), (.0295, 1.5570)], .0014), ([(.0480, 1.6100), (.0500, 1.5950), (.0450, 1.5820)], .0014)): D('fold', pen_(pts, w_), 'line', 2, .003, True)
        for y in (1.6860, 1.6690): D('fore', pen_([(-.028, y), (0, y + .0014), (.026, y)], .0012), 'line', 2)
    cols = dict(white=rgb('e8e0cf'), ink=INKC, line=LINE, hair=rgb(hair), grey=rgb('8f8c86'), lip=S * [.92, .62, .56])
    for q in kit.parts: put(q['v'], q['F'], cols[q['mat']], 'mark')
    az = lambda p: np.abs(np.arctan2(p[..., 0], p[..., 2] - .01)); hl = dict(bob=PI([0, .55, .80, 1.2, 1.8, 3.2], [1.672, 1.670, 1.60, 1.560, 1.545, 1.540]), knot=PI([0, .5, .95, 1.35, 1.8, 3.2], [1.712, 1.706, 1.668, 1.625, 1.585, 1.560]), sides=PI([0, 1.0, 1.35, 1.8, 3.2], [1.80, 1.79, 1.655, 1.625, 1.610]), scarf=PI([0, .6, 1.1, 1.6, 3.2], [1.694, 1.688, 1.655, 1.60, 1.560]))[style]; th = dict(bob=.017, knot=.008, sides=.009, scarf=.0125)[style]
    def hairf(p): d = base(p) - th + .0022 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 34 + 3 * np.sin(p[..., 1] * 60)) * (style != 'scarf'); lo = hl(np.clip(az(p), 0, 3.2)).astype(np.float32) - p[..., 1] + .004 * np.sin(p[..., 0] * 170) * (style == 'bob'); d = smax(d, lo, .006); return smax(d, p[..., 1] - 1.690, .012) if style == 'sides' else d
    v, F = mc(hairf, (-.12, 1.50, -.13), (.12, 1.78, .14), .0036, 5200); HC = rgb(hair); put(v, F, HC * (1 + .10 * noise(v, 50, 2))[:, None], 'cloth' if style == 'scarf' else 'skin')
    if style == 'knot': a = [(0, 1.735, -.055), (0, 1.752, -.025), (0, 1.750, .015)]; q = P.pole(T(a), np.array([.017, .013, .010]) * scale, lin(HC), 8); P.pole(T([(0, 1.738, -.052), (0, 1.746, -.040)]), .0185 * scale, lin(rgb('b7ab92')), 8); _k(P, 2)
    if style == 'scarf':     # knot at the back and two short ends
        P.solid(*(lambda vF: (T(vF[0]), vF[1]))(mc(lambda p: smin(ell(p, (0, 1.595, -.108), (.026, .017, .017)), np.minimum(cap(p, (0, 1.592, -.112), (.034, 1.548, -.128), .012, .017), cap(p, (0, 1.592, -.112), (-.030, 1.540, -.126), .012, .016)), .008), (-.07, 1.50, -.16), (.07, 1.63, -.08), .004, 600)), lin(HC * .94), kind='cloth'); P.s['cloth'][-1]['uv'] = np.zeros((len(P.s['cloth'][-1]['v']), 2)) + 2.; [P.line(T([(s * .045, 1.735, .062), (s * .064, 1.70, .030), (s * .066, 1.66, -.02)]) * 1.012, .8, (s, .5, .2), lift=.002) for s in (1, -1)]
    if style in ('bob', 'knot', 'sides'):
        r = np.random.default_rng(5)
        for a in [x for x in np.linspace(-2.9, 2.9, 15) if style != 'sides' or abs(x) > 1.4]: q = np.array([[np.sin(a) * .09, y, .01 + np.cos(a) * .09] for y in np.linspace(1.74 if style != 'sides' else 1.683, max(float(hl(min(abs(a), 3.2))) + .012, 1.55), 6)]); (lambda wg: P.line(T(wg[0]), .6, wg[1], lift=.002) if np.linalg.norm(wg[0] - q, axis=1).max() < .06 else 0)(onto(hairf, q))
    if beard: v, F = mc(lambda p: smax(smax(base(p) - .009 + .0025 * np.sin(p[..., 0] * 240 + p[..., 1] * 60), p[..., 1] - (1.5600 + 1.1 * np.maximum(np.abs(p[..., 0]) - .022, 0)), .004), -(p[..., 2] - .015), .004), (-.08, 1.50, .0), (.08, 1.62, .14), .003, 1400); put(v, F, rgb(beard)); v, F = mc(lambda p: np.minimum(cap(mirror(p), (.004, 1.5790, .1155), (.024, 1.5700, .1010), .0042, .0026), 1.), (-.04, 1.55, .08), (.04, 1.60, .13), .0018, 300); put(v, F, rgb(beard)); v, F = mc(lambda p: ell(p, (0, 1.520, .088), (.022, .036, .013)) + .003 * np.sin(p[..., 0] * 260), (-.04, 1.47, .06), (.04, 1.57, .12), .003, 500); put(v, F, rgb(beard))
    return T
def _k(P, n):       # the last n poles were made of the world's paint; dress them as skin-smooth parts instead
    for a in P.s.pop('paint', []): a['uv'] = np.zeros((len(a['v']), 2)) + 2.; P.s.setdefault('skin', []).append(a)
def solidify(P, shift=(0, 0, 0)):
    """world paint parts (tools, sandals) wear the characters' paint, so nothing swims when they move"""
    for a in P.s.pop('paint', []): c = a['c'].copy(); c[:, :3] = lin(c[:, :3]); a['c'] = c; a['uv'] = np.stack([a['v'][:, 0] + a['v'][:, 2], a['v'][:, 1]], 1) + 2.; P.s.setdefault('cloth', []).append(a)
    return moved(P, shift)
def moved(P, by):
    for L in P.s.values():
        for a in L: a['v'] = a['v'] + np.asarray(by, float)
    return P
def vee(q, yb, k=.44, back=None):
    """the opening of a crossed robe: a V in front, a small scoop behind"""
    d = smax((np.abs(q[..., 0]) - k * (q[..., 1] - yb)) * .9, -(q[..., 2] - .0), .01); return d if back is None else np.minimum(d, cap(q, *back))
def sandal(P, at, yaw, k=1.):
    M = turn('y', yaw) * k; P.solid(*(lambda vF: (vF[0] @ M.T + at, vF[1]))(mc(lambda p: smax(ell(p, (0, .015, .02), (.050, .030, .132)), np.abs(p[..., 1] - .012) - .012, .004), (-.07, -.02, -.13), (.07, .05, .17), .006, 300)), rgb('a08a5a')); [P.line((np.array([(0, .062, .085), (s * .022, .066, .04), (s * .043, .03, -.005)]) @ M.T + at), 1.1, (0, 1, 0), lift=.004) for s in (1, -1)]
def foot(P, at, yaw, skin, k=1.):
    M = turn('y', yaw); f = lambda p: (lambda q: smin(smin(ell(q, (0, .050, .035), (.040, .030, .100)), ell(q, (0, .062, -.045), (.033, .045, .040)), .03), cap(q, (0, .07, -.04), (0, .16, -.045), .034, .036), .03))(((p - np.asarray(at, np.float32)) @ M.astype(np.float32)) / k) * k; cloth(P, f, np.array(at) - [.17, .02, .17], np.array(at) + [.17, .18, .19], skin, .006, 700, 'skin'); sandal(P, at, yaw, k)

# ---------- the four ----------
def done(name, parts, joints):
    for n, p in parts.items(): p.name = f'v_{name}_{n}'
    INFO[name] = joints; return list(parts.values())
def old_man():
    """sits on the bench, back bent, pipe in his hand. Bench seat at 0.445"""
    B, T_, HD, A = [Piece('x') for _ in range(4)]; sk = rgb('ad8b6d'); robe, vest, leg = rgb('7a6d5c'), rgb('535e69'), rgb('8d8470'); hip = np.array([0, .56, 0.]); neck = np.array([0, 1.055, .125])
    def low(p): m = mirror(p); d = ell(p, (0, .545, -.02), (.175, .115, .155)); d = smin(d, cap(m, (.085, .555, .03), (.125, .520, .40), .095, .083), .05); d = smin(d, cap(m, (.125, .510, .40), (.130, .305, .425), .078, .072), .03); return smax(d + .006 * np.sin(p[..., 0] * 60 + p[..., 2] * 25), .447 - p[..., 1] - .4 * (p[..., 2] > .30), .008)
    cloth(B, low, (-.25, .25, -.22), (.25, .70, .53), robe, .008, 2600); folds(B, low, [[(.02, .66, .05), (.03, .64, .20), (.035, .60, .36)], [(-.03, .66, .03), (-.05, .63, .22), (-.055, .57, .40)], [(.17, .60, .10), (.19, .58, .26), (.19, .50, .42)], [(-.18, .60, .08), (-.195, .57, .28), (-.19, .47, .43)]])
    for s in (1, -1): f = lambda p, s=s: cap(p, (s * .130, .33, .425), (s * .135, .13, .445), .050, .037); cloth(B, f, (s * .13 - .08, .10, .35), (s * .13 + .08, .36, .52), leg, .006, 600); [folds(B, f, [[(s * .13 - .05, y, .47), (s * .13, y - .012, .49), (s * .13 + .05, y, .47)]], .9) for y in (.28, .24, .20, .16)]; foot(B, (s * .138, .0, .470), s * 10, sk)
    def top(p):
        m = mirror(p); d = cap(p, (0, .57, -.02), (0, .74, -.035), .142, .140); d = smin(d, ell(p, (0, .86, .000), (.168, .165, .128)), .06); d = smin(d, cap(m, (.05, 1.000, .055), (.150, .965, .040), .060, .062), .05); return d
    nv = lambda p: vee(p - np.array([0, 0, .03], np.float32), .880, .34, ((0, 1.04, .02), (0, 1.12, .03), .062, .074)); cloth(T_, lambda p: smax(top(p), -nv(p), .006), (-.26, .52, -.20), (.26, 1.10, .20), robe, .0075, 2400); cloth(T_, lambda p: smax(top(p) + .010, .84 - p[..., 1], .01), (-.14, .8, -.05), (.14, 1.10, .2), sk, .008, 600, 'skin'); v, F = mc(lambda p: smax(smax(np.abs(top(p) - .003) - .0055, np.abs(nv(p) - .010) - .0125, .003), .80 - p[..., 1], .004), (-.16, .78, -.12), (.16, 1.10, .2), .0055, 1000); T_.solid(v.astype(float), F, rgb('b5aa94'))
    def vestf(p): d = top(p) - .014; d = smax(d, .60 - p[..., 1], .006); d = smax(d, -(np.abs(p[..., 0]) * -1 + .038 + .10 * np.clip(1.05 - p[..., 1], 0, .5) * 1.) * 1. * (p[..., 2] > 0) - 9. * (p[..., 2] <= 0), .006); return smax(d, -cap(p, (0, .99, .08), (0, 1.14, .10), .082, .100), .008)
    cloth(T_, vestf, (-.27, .55, -.22), (.27, 1.10, .22), vest, .0075, 2600); folds(T_, vestf, [[(-.02, .98, -.10), (-.01, .86, -.16), (.0, .74, -.17)], [(.09, .95, -.08), (.10, .84, -.13), (.07, .72, -.15)], [(-.10, .94, -.08), (-.11, .82, -.13), (-.09, .70, -.15)], [(.12, .90, .10), (.13, .78, .11), (.12, .66, .11)]])
    v, F = mc(lambda p: np.maximum(np.abs(top(p) - .008) - .006, np.abs(p[..., 1] - .635 - .03 * p[..., 2]) - .030), (-.24, .56, -.22), (.24, .72, .20), .007, 900); T_.solid(v.astype(float), F, rgb('4a3d33'))
    a, b, k = .255, .235, 1.; S = np.array([.165, .965, .03]); L = Piece('x'); L.pole([(0, 0, 0), (0, 0, -.13), (0, 0, -.235)], .0052, rgb('5b4334'), 6); L.pole([(0, 0, .001), (0, 0, -.030)], .0060, rgb('8a7a4c'), 7); L.pole([(0, 0, -.215), (0, 0, -.262), (0, .004, -.270), (0, .024, -.272)], [.0062, .0080, .0100, .0125], rgb('8a7a4c'), 7)      # the pipe: mouthpiece at the origin, bowl at -z
    ar = arm('old_man', a, b, k, sk, robe, 'long')
    for n, e in (('head', 'smile'), ('look', 'narrow')): HD = Piece('x'); head(HD, 'old', 'ad8b6d', '9b9790', 'sides', 1.0, .98, e, '97938b'); ar[n] = HD
    solidify(B); return done('old_man', dict(base=B, top=solidify(T_, -hip), tool=solidify(L), **ar), dict(top=hip.tolist(), head=neck.tolist(), head_pitch=2., arms=limbs(S * [-1, 1, 1], S, a, b, k)))
def legs_robe(P, color, hem=.10, w0=.150, w1=.185, d0=.115, d1=.150, y1=.92, sway=.012, over=None):
    def f(p):
        y = np.clip(p[..., 1], hem - .02, y1 + .05); t = np.clip((y - hem) / (y1 - hem), 0, 1); w = w1 + (w0 - w1) * t ** .7 + .012 * np.sin(np.pi * t); d = d1 + (d0 - d1) * t ** .7; a = np.arctan2(p[..., 0] / w, p[..., 2] / d); r = np.sqrt((p[..., 0] / w) ** 2 + (p[..., 2] / d) ** 2) - (1 + sway / w * np.sin(a * 7 + 2 * t) * (1 - t) ** .8); q = r * np.minimum(w, d); return smax(smax(q, hem - p[..., 1], .008), p[..., 1] - y1, .02)
    cloth(P, f, (-w1 - .05, hem - .03, -d1 - .06), (w1 + .05, y1 + .04, d1 + .06), color, .008, 2600); return f
def woman():
    """sweeps the yard. Both hands on the broom; her upper body turns with it"""
    B, T_, HD = [Piece('x') for _ in range(3)]; sk = rgb('c6a284'); robe, apron, obi = rgb('66757f'), rgb('b5aa90'), rgb('74503f'); hip = np.array([0, .90, .0]); lean = turn('x', 13); up = lambda q: lean @ (np.asarray(q, float) - hip) + hip; inv = lambda p: (p - hip.astype(np.float32)) @ lean.astype(np.float32) + hip.astype(np.float32)
    f = legs_robe(B, robe, .115, .150, .205, .118, .165, .93); folds(B, f, [[(x * .75, .84, z), (x, .55, z * 1.1), (x * 1.08, .20, z * 1.15)] for x, z in ((.10, .10), (-.11, .09), (.15, .0), (-.155, .0), (.09, -.12), (-.06, -.13))], 1.)
    af = lambda p: smax(smax(f(p) - .007, -(p[..., 2] - .035), .01), np.maximum(.36 - p[..., 1], np.abs(p[..., 0]) - .125), .006); cloth(B, af, (-.2, .32, .0), (.2, .97, .22), apron, .007, 1200); folds(B, af, [[(.05, .85, .13), (.06, .65, .15), (.055, .42, .16)], [(-.045, .84, .13), (-.05, .60, .15), (-.06, .42, .16)]], .8)
    for s in (1, -1): foot(B, (s * .112, 0, .035 + .060 * s), s * 12, sk, .92)
    leaves(B, (.60, .66), 95, .24, .085, 4); leaves(B, (.10, .72), 16, .75, .0, 5)
    def top0(p): m = mirror(p); d = cap(p, (0, .90, 0), (0, 1.03, -.005), .124, .118); d = smin(d, ell(p, (0, 1.15, .004), (.142, .150, .105)), .05); d = smin(d, ell(m, (.052, 1.155, .066), (.052, .050, .040)), .03); return smin(d, cap(m, (.04, 1.285, -.006), (.128, 1.262, -.006), .050, .050), .04)
    top = lambda p: top0(inv(p)); neckh = lambda p: vee(inv(p), 1.150, .36, ((0, 1.335, .0), (0, 1.42, .0), .054, .066)); cloth(T_, lambda p: smax(top(p), -neckh(p), .006), (-.24, .85, -.16), (.24, 1.37, .28), robe, .007, 2600); cloth(T_, lambda p: smax(top(p) + .010, 1.10 - inv(p)[..., 1], .01), (-.12, 1.0, -.08), (.12, 1.37, .28), sk, .007, 700, 'skin')
    col = lambda p: smax(smax(np.abs(top(p) - .003) - .0055, np.abs(neckh(p) - .010) - .0125, .003), 1.055 - inv(p)[..., 1], .004); v, F = mc(col, (-.15, 1.0, -.12), (.15, 1.38, .28), .005, 1100); T_.solid(v.astype(float), F, rgb('c9bfa8'))
    ob = lambda p: np.maximum(np.abs(top(p) - .010) - .009, np.abs(inv(p)[..., 1] - .985) - .052); v, F = mc(ob, (-.2, .88, -.17), (.2, 1.10, .22), .006, 1000); T_.solid(v.astype(float), F, obi); v, F = mc(lambda p: rbox(inv(p), (0, .99, -.150), (.075, .055, .030), .02), (-.12, .88, -.24), (.12, 1.10, -.06), .007, 400); T_.solid(v.astype(float), F, obi * .92)
    folds(T_, top, [[up((.03, 1.20, .12)), up((.07, 1.12, .11)), up((.10, 1.05, .08))], [up((-.10, 1.24, -.09)), up((-.05, 1.14, -.11)), up((-.02, 1.05, -.12))], [up((.10, 1.24, -.09)), up((.06, 1.13, -.11)), up((.03, 1.05, -.12))], [up((-.004, 1.150, .13)), up((-.030, 1.09, .12)), up((-.052, 1.045, .11))]], 1.1)
    L = Piece('x'); L.pole([(0, .02, 0), (.004, .7, .003), (0, 1.33, 0)], .0115, rgb('a09560'), 7); r = np.random.default_rng(3)      # the broom stands on its twigs: origin at the ground, bamboo along +y
    for i in range(34): e = r.normal(0, 1, 2); e = e / max(np.linalg.norm(e), 1); L.pole([(e[0] * .012, .235, e[1] * .012), (e[0] * .085, .07, e[1] * .034), (e[0] * .165, r.uniform(-.01, .02), e[1] * .06)], [.006, .005, .002], rgb('86704a') * r.uniform(.8, 1.15), 4)
    for t in (.205, .145): L.pole([(0, t - .008, 0), (0, t + .008, 0)], .024, rgb('5a4a36'), 8)
    a, b, k = .250, .235, .88; ar = arm('woman', a, b, k, sk, robe, 'tied')
    for n, e in (('head', 'down'), ('look', 'open')): HD = Piece('x'); head(HD, 'woman', 'c6a284', '96655a', 'scarf', .94, .97, e, sex='f'); ar[n] = HD
    neck = up((0, 1.302, -.004)); solidify(B); return done('woman', dict(base=B, top=solidify(T_, -hip), tool=solidify(L), **ar), dict(top=hip.tolist(), head=neck.tolist(), head_pitch=16., arms=limbs(up((-.150, 1.262, -.004)), up((.150, 1.262, -.004)), a, b, k)))
def farmer():
    """hoes his field. His arms and the hoe turn at the shoulders, his back at the hips"""
    B, T_, HD, A = [Piece('x') for _ in range(4)]; sk = rgb('9a765a'); jacket, trouser, wrap_ = rgb('707660'), rgb('4f5761'), rgb('a2957a'); hip = np.array([0, .86, 0.]); lean = turn('x', 20); up = lambda q: lean @ (np.asarray(q, float) - hip) + hip; inv = lambda p: (p - hip.astype(np.float32)) @ lean.astype(np.float32) + hip.astype(np.float32); FT = ((.150, .0, .175), (-.165, .0, -.150))
    lf = lambda p: np.minimum.reduce([smin(cap(p, (s * .080, .86, 0), (s * .125, .47, z * .62 + .05), .098, .070), cap(p, (s * .125, .47, z * .62 + .05), (s * .150, .12, z - .02), .066, .048), .03) for s, z in ((1, .175), (-1, -.150))]); pants = lambda p: smin(lf(p), ell(p, (0, .885, -.01), (.158, .105, .122)), .04) + .004 * np.sin(p[..., 1] * 48 + p[..., 0] * 20); cloth(B, pants, (-.28, .08, -.28), (.28, 1.0, .33), trouser, .008, 3200); folds(B, pants, [[(.17, .62, .10), (.12, .57, .17), (.07, .58, .15)], [(-.17, .60, .02), (-.13, .55, .09), (-.08, .57, .06)], [(.02, .80, .10), (.06, .72, .11), (.10, .66, .13)], [(-.02, .80, .09), (-.07, .71, .08), (-.12, .64, .06)]])
    for (x, _, z), s in zip(FT, (1, -1)): f = lambda p, x=x, z=z, s=s: cap(p, (s * .138, .36, z * .82 + .02), (x, .12, z - .02), .063, .050) + .0022 * np.sin(p[..., 1] * 190); cloth(B, f, (x - .1, .09, z - .16), (x + .1, .40, z + .16), wrap_, .0055, 1100); foot(B, (x, 0, z), s * 16, sk, 1.04)
    def top0(p): m = mirror(p); d = cap(p, (0, .86, 0), (0, 1.02, -.006), .150, .146); d = smin(d, ell(p, (0, 1.18, .0), (.186, .180, .130)), .06); return smin(d, cap(m, (.05, 1.345, -.008), (.172, 1.318, -.008), .064, .066), .05)
    top = lambda p: top0(inv(p)); neckh = lambda p: vee(inv(p), 1.130, .34, ((0, 1.41, .0), (0, 1.50, .0), .066, .080))
    def jk(p): q = inv(p); d = top(p) - .010; sk_ = smax(cap(q, (0, .84, 0), (0, .76, 0), .172, .186), .745 - q[..., 1], .008); return smax(smin(d, sk_, .03), -neckh(p), .006)
    cloth(T_, jk, (-.32, .70, -.24), (.32, 1.45, .42), jacket, .008, 3200, shade=lambda v: 1 - .12 * ss(1.0, .8, v[:, 1])); cloth(T_, lambda p: smax(top(p) + .012, .95 - inv(p)[..., 1], .01), (-.2, 1.0, -.1), (.2, 1.44, .42), sk, .009, 900, 'skin')
    col = lambda p: smax(smax(np.abs(top(p) - .013) - .006, np.abs(neckh(p) - .012) - .018, .003), .96 - inv(p)[..., 1], .004); v, F = mc(col, (-.2, 1.0, -.15), (.2, 1.47, .45), .0065, 1300); T_.solid(v.astype(float), F, rgb('3f4650')); ob = lambda p: np.maximum(np.abs(jk(p) - .006) - .008, np.abs(inv(p)[..., 1] - .925) - .032); v, F = mc(ob, (-.3, .8, -.24), (.3, 1.06, .3), .007, 1000); T_.solid(v.astype(float), F, rgb('5b4436')); folds(T_, jk, [[up((-.12, 1.32, -.12)), up((-.06, 1.18, -.14)), up((-.03, 1.02, -.15))], [up((.12, 1.32, -.12)), up((.07, 1.17, -.14)), up((.03, 1.00, -.15))], [up((.15, 1.20, .09)), up((.11, 1.08, .12)), up((.05, .98, .14))]])
    L = Piece('x'); L.pole([(0, 0, -.075), (0, .008, .6), (0, 0, 1.27)], .0165, rgb('8a7150'), 8); v, F = mc(lambda p: rbox(p, (0, 0, 0), (.062, .115, .010), .006), (-.08, -.14, -.02), (.08, .14, .02), .006, 200); L.solid(v @ turn('x', -14).T + [0, -.085, 1.245], F, rgb('55565a')); L.pole([(0, 0, 1.225), (0, 0, 1.285)], .030, rgb('5a4a3a'), 8)      # the hoe: the rear hand at the origin, blade at +z, its edge at -y
    a, b, k = .290, .270, 1.05; ar = arm('farmer', a, b, k, sk, jacket, 'short')
    T = head(HD, 'man', 'd4ab86', '241f1e', 'knot', 1.0, 1.05, 'open'); hatc = T([0, 1.712, -.004]); ang = np.linspace(0, 2 * np.pi, 41)[:-1]; rr = np.array([.0, .05, .12, .19, .245, .243, .18, .10, .0]); yy = np.array([.105, .088, .050, .012, -.022, -.030, -.004, .034, .070]); V = np.stack([rr[:, None] * np.cos(ang), np.repeat(yy[:, None], 40, 1) + .004 * np.sin(ang * 5), rr[:, None] * np.sin(ang)], -1).reshape(-1, 3); F = np.array([[i * 40 + j, (i + 1) * 40 + j, i * 40 + (j + 1) % 40] for i in range(8) for j in range(40)] + [[i * 40 + (j + 1) % 40, (i + 1) * 40 + j, (i + 1) * 40 + (j + 1) % 40] for i in range(8) for j in range(40)]); q = V[F]; F = F if np.einsum('ij,ij->i', q[:, 0] - [0, .03, 0], np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])).sum() > 0 else F[:, ::-1]; tilt = turn('x', 8); HD.solid(V @ tilt.T + hatc, F, rgb('a8956a') * (1 + .08 * noise(V, 40, 1))[:, None])
    for r_ in (.06, .10, .14, .18, .22): a_ = np.linspace(0, 2 * np.pi, 41); y_ = np.interp(r_, rr[:5], yy[:5]); HD.line(np.stack([np.cos(a_) * r_, 0 * a_ + y_ + .003, np.sin(a_) * r_], 1) @ tilt.T + hatc, .6, np.stack([np.cos(a_) * .4, 0 * a_ + 1, np.sin(a_) * .4], 1), taper=False, tone=0.)
    for a_ in np.linspace(0, 6.28, 19)[:-1]: HD.line(np.array([[np.cos(a_) * r_, np.interp(r_, rr[:5], yy[:5]) + .004, np.sin(a_) * r_] for r_ in (.02, .09, .16, .238)]) @ tilt.T + hatc, .7, (np.cos(a_) * .4, 1, np.sin(a_) * .4))
    [HD.line(T([(s * .076, 1.70, .02), (s * .074, 1.62, .045), (s * .045, 1.555, .070), (0, 1.530, .085)]) * [1.03, 1, 1.02], 1.5, (s, 0, .6), taper=False) for s in (1, -1)]; solidify(HD); solidify(B); neck = up((0, 1.385, -.006))
    return done('farmer', dict(base=B, top=solidify(T_, -hip), tool=solidify(L), head=HD, **ar), dict(top=hip.tolist(), head=neck.tolist(), head_pitch=14., arms=limbs(up((-.200, 1.312, -.008)), up((.200, 1.312, -.008)), a, b, k)))
def child():
    """crouches and holds out a hand to the dog"""
    B, T_, HD, A = [Piece('x') for _ in range(4)]; sk = rgb('caa585'); robe, obi = rgb('9b8762'), rgb('7f5146'); hip = np.array([0, .30, -.05]); neck = np.array([0, .578, .040])
    def low(p): m = mirror(p); d = ell(p, (0, .235, -.075), (.140, .110, .120)); d = smin(d, cap(m, (.070, .245, -.03), (.100, .330, .175), .075, .062), .04); return smin(d, cap(m, (.100, .322, .175), (.095, .150, .060), .058, .054), .03)
    cloth(B, low, (-.22, .06, -.23), (.22, .43, .27), robe, .007, 2400); folds(B, low, [[(.07, .33, .0), (.10, .36, .09), (.10, .385, .17)], [(-.07, .33, .0), (-.10, .36, .09), (-.10, .385, .17)], [(.03, .30, .06), (.03, .27, .10), (.03, .20, .09)], [(.14, .25, -.05), (.15, .27, .04), (.15, .27, .12)]], .8)
    for s in (1, -1): cloth(B, lambda p, s=s: cap(p, (s * .096, .17, .062), (s * .094, .07, .050), .034, .027), (s * .096 - .05, .04, .0), (s * .096 + .05, .22, .11), sk, .005, 300, 'skin'); foot(B, (s * .096, 0, .092), s * 14, sk, .74)
    top = lambda p: smin(smin(cap(p, (0, .28, -.075), (0, .40, -.045), .104, .102), ell(p, (0, .475, -.005), (.112, .105, .088)), .05), cap(mirror(p), (.03, .560, .028), (.095, .545, .025), .041, .042), .035); neckh = lambda p: vee(p, .485, .36, ((0, .592, .02), (0, .66, .02), .040, .048))
    cloth(T_, lambda p: smax(top(p), -neckh(p), .006), (-.18, .16, -.21), (.18, .64, .14), robe, .0065, 2000); cloth(T_, lambda p: smax(top(p) + .008, .46 - p[..., 1], .01), (-.1, .40, -.06), (.1, .64, .14), sk, .006, 500, 'skin'); v, F = mc(lambda p: smax(smax(np.abs(top(p) - .003) - .0045, np.abs(neckh(p) - .008) - .010, .003), .425 - p[..., 1], .004), (-.13, .40, -.08), (.13, .65, .16), .005, 800); T_.solid(v.astype(float), F, rgb('cdbf9e')); v, F = mc(lambda p: np.maximum(np.abs(top(p) - .007) - .007, np.abs(p[..., 1] - .375 - .25 * (p[..., 2] + .05)) - .024), (-.17, .30, -.21), (.17, .46, .11), .006, 700); T_.solid(v.astype(float), F, obi); v, F = mc(lambda p: smin(np.minimum(cap(p, (0, .345, -.165), (.055, .375, -.185), .015, .022), cap(p, (0, .345, -.165), (-.055, .370, -.185), .015, .022)), ell(p, (0, .345, -.165), (.018, .018, .016)), .006), (-.1, .30, -.23), (.1, .42, -.13), .005, 400); T_.solid(v.astype(float), F, obi)
    a, b, k = .170, .160, .66; ar = arm('child', a, b, k, sk, robe, 'long', 'palm')
    head(HD, 'child', 'caa585', '2a2322', 'bob', .93, 1.02, 'open'); solidify(B); return done('child', dict(base=B, top=solidify(T_, -hip), head=HD, **ar), dict(top=hip.tolist(), head=neck.tolist(), head_pitch=12., arms=limbs((-.110, .545, .025), (.110, .545, .025), a, b, k)))
if __name__ == '__main__':
    o = Path(__file__).parent / 'out'
    for f in (old_man, woman, farmer, child):
        ps = f(); save(o / f'v_{f.__name__}.glb', ps); print(f.__name__, [(p.name.split('_')[-1], sum(p.tris().values())) for p in ps])
    json.dump(INFO, open(o / 'villagers.json', 'w'))
