"""The signs of Heron and Thorn, as flat shapes in metres: x = to the right as you look at it, y = height on his body.
Heron is a circle: a rose window built like kumiko, whose lights grow into wings and a tail. The window is the bird.
Thorn is a pointed arch: its middle bar is a spine, its branches are ribs, and they break out of the frame as thorns.
Both speak the same language: heavy where a stroke begins, hair-thin where it ends. No crosses, no skulls, no letters.

    python signs.py /tmp/sheet.png        draws both flat, to judge them before they are sculpted
"""
import numpy as np
from shapely.geometry import Polygon, Point, LineString, box as sbox
from shapely.ops import unary_union
from shapely import affinity
from scipy.interpolate import CubicSpline

def curve(pts, n=48): pts = np.array(pts, float); return CubicSpline(np.linspace(0, 1, len(pts)), pts)(np.linspace(0, 1, n)) if len(pts) > 2 else np.linspace(pts[0], pts[1], n)
def bar(pts, w, taper=None):
    """A bar of tracery. taper = [(where, share of the width), ...]"""
    c = curve(pts); d = np.gradient(c, axis=0); n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]; t = np.linspace(0, 1, len(c))
    k = np.ones(len(c)) if taper is None else np.interp(t, *zip(*taper)); h = np.maximum(w * k, .0008)[:, None] / 2; return Polygon(np.vstack([c + n * h, (c - n * h)[::-1]])).buffer(0)
SPIKE = [(0, .75), (.22, 1.), (.6, .55), (1, .05)]
def spike(pts, w, barbs=()):
    """A thorn: thick near the root, out to nothing. barbs = [(where, side, length)] stand on it like the thorns of a rose."""
    o = [bar(pts, w, SPIKE)]; c = curve(pts); d = np.gradient(c, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; n = np.stack([-d[:, 1], d[:, 0]], 1)
    for at, side, ln in barbs:
        i = int(at * 47); k = w * np.interp(at, *zip(*SPIKE)); b = c[i]; tip = b + (d[i] * .62 + n[i] * side * .80) * ln; o.append(Polygon([b - d[i] * k * 1.1, b + d[i] * .30 * ln + n[i] * side * ln * .26, tip, b + d[i] * k * 1.5 + n[i] * side * k * .2, b + d[i] * k * 1.8]).buffer(0))
    return unary_union(o)
def lancet(base, tip, w, belly=.42, foot=.35):
    """A pointed arch lying anywhere: from a narrow foot, widest at `belly`, to a sharp point."""
    a, b = np.array(base, float), np.array(tip, float); L = np.linalg.norm(b - a); x = (b - a) / L; n = np.array([-x[1], x[0]]); t = np.linspace(0, 1, 40)
    p = np.where(t < belly, foot + (1 - foot) * np.sin(np.clip(t / belly, 0, 1) * np.pi / 2) ** .9, np.sqrt(np.maximum(1 - ((t - belly) / (1 - belly)) ** 2, 0)) * .55 + .45 * (1 - (t - belly) / (1 - belly)) ** 1.0)
    p[-1] = 0; q = a + np.outer(t * L, x); return Polygon(np.vstack([q + n * (p * w / 2)[:, None], (q - n * (p * w / 2)[:, None])[::-1]])).buffer(0)
both = lambda g: unary_union([g, affinity.scale(g, -1, 1, origin=(0, 0))])
rim = lambda g, w: g.difference(g.buffer(-w, join_style=2))
def feather(base, tip, w, line, quill=True):
    """A lancet with its frame and its quill: (bars, glass)."""
    g = lancet(base, tip, w); a, b = np.array(base, float), np.array(tip, float); f = rim(g, line)
    if quill: f = unary_union([f, bar([a, a + (b - a) * .80], line * .95, [(0, 1.1), (.7, .7), (1, .2)])])
    return f, g

def rose(cx, cy, R, n=8, w=.0085, turn=0., eye=.30):
    """Round window: ring, n pointed lights, a cusp in each corner, a star of kumiko in the middle. -> (bars, glass)"""
    c = np.array([cx, cy]); disc = Point(cx, cy).buffer(R, 64); o = [disc.difference(Point(cx, cy).buffer(R - w, 64)), Point(cx, cy).buffer(R * eye + w * .35, 48).difference(Point(cx, cy).buffer(R * eye - w * .35, 48))]
    for i in range(n):
        a = turn + 2 * np.pi * i / n; r = np.array([np.sin(a), np.cos(a)]); s = np.array([r[1], -r[0]]); h = np.pi / n
        L = Polygon([c + (r * np.cos(q) + s * np.sin(q)) * R * eye for q in np.linspace(-h, h, 8)] + [c + r * R * .62 + s * R * .62 * np.tan(h) * .98, c + r * R * .80 + s * R * .30 * np.tan(h) * 2.0, c + r * R * .965, c + r * R * .80 - s * R * .30 * np.tan(h) * 2.0, c + r * R * .62 - s * R * .62 * np.tan(h) * .98]).buffer(0)
        o.append(rim(L.buffer(w * .32), w * .72))
        if eye > .2: o.append(bar([c, c + r * R * eye], w * .55)); o.append(bar([c + (r * np.cos(h) + s * np.sin(h)) * R * .80, c + (r * np.cos(h) + s * np.sin(h)) * R], w * .9, [(0, .1), (1, 1.6)]))
    return unary_union(o).intersection(disc), disc

def slats(L, line):
    """Feathers laid over one another like the slats of a blind, the last one on top. L = [(root, tip, width)]"""
    B = Polygon(); G = Polygon()
    for root, tip, w in L: f, g = feather(root, tip, w, line); B = unary_union([B.difference(g), f]); G = unary_union([G, g])
    return B, G
def join(*L):
    """Signs on top of one another: the later one covers the earlier one. The dark ground reaches a little past the bars, so white stands out on white."""
    B = Polygon(); G = Polygon()
    for b, g in L: B = unary_union([B.difference(g), b]); G = unary_union([G, g])
    return B, G.buffer(.0042)
def turned(f, r, a, cy): a = np.radians(a); return np.array([np.sin(a) * r, cy + np.cos(a) * r])
def heron_back():
    cy = 1.322; R = .086; r = R - .012; far = [(.150, 1.168), (.186, 1.212), (.210, 1.268), (.222, 1.332), (.216, 1.398), (.186, 1.446)]; near = [(.104, 1.186), (.128, 1.222), (.142, 1.268), (.150, 1.318), (.146, 1.368), (.128, 1.410)]
    # wings in two rows: long feathers behind, short ones over them, and all of them grow out of the window
    W1 = slats([(turned(0, r, a, cy), t, w) for a, t, w in zip((148, 130, 111, 92, 73, 56), far, (.044, .048, .052, .054, .052, .044))], .0062)
    W2 = slats([(turned(0, r, a, cy), t, w) for a, t, w in zip((139, 121, 102, 83, 65, 50), near, (.036, .040, .044, .044, .042, .036))], .0058)
    T = slats([((.034, cy - .070), (.066, 1.140), .036), ((.016, cy - .074), (.032, 1.126), .036)], .0060); T0 = feather((0, cy - .070), (0, 1.112), .042, .0064)
    return join(*[(both(b), both(g)) for b, g in (W1, W2, T)], T0, rose(0, cy, R))
def heron_chest():
    # the same wings, folded over his heart: they meet in the middle in pointed arches
    W = slats([((.140, 1.196), (.004, 1.116), .044), ((.156, 1.238), (.004, 1.152), .052), ((.168, 1.284), (.004, 1.192), .056), ((.174, 1.330), (.030, 1.262), .054), ((.168, 1.372), (.044, 1.318), .050), ((.144, 1.404), (.050, 1.362), .040)], .0066)
    return join((both(W[0]), both(W[1])), rose(0, 1.322, .064, 8, .0074, 0, .28))
def vertebra(y, s):
    return unary_union([Polygon([(0, y - .020 * s), (.0125 * s, y - .002 * s), (.0150 * s, y + .010 * s), (.0050 * s, y + .0135 * s), (0, y + .0100 * s), (-.0050 * s, y + .0135 * s), (-.0150 * s, y + .010 * s), (-.0125 * s, y - .002 * s)])])
def thorn_back():
    b = [vertebra(y, s) for y, s in zip(1.420 - np.cumsum([0, .029, .030, .031, .032, .033, .033, .032, .031, .029]), (.95, 1.05, 1.18, 1.28, 1.34, 1.34, 1.28, 1.18, 1.05, .9))]
    arch = [(.004, 1.112), (.064, 1.150), (.110, 1.225), (.108, 1.298), (.058, 1.376), (.004, 1.436)]; b.append(both(bar(arch, .0112, [(0, .35), (.2, 1), (.75, 1.), (1, .55)])))
    window = Polygon(np.vstack([curve(arch), curve(arch)[::-1] * [-1, 1]])).buffer(0)
    # ribs: they leave the spine, rise, and end in the frame; between them stand pointed lights
    for y0, a, e, w in ((1.176, (.040, 1.190), (.098, 1.258), .0092), (1.232, (.036, 1.252), (.106, 1.312), .0098), (1.284, (.030, 1.304), (.074, 1.358), .0092), (1.334, (.018, 1.352), (.036, 1.402), .0078)): b.append(both(bar([(.004, y0), a, e], w, [(0, 1.25), (.5, .85), (1, .75)])))
    for y0, a, e, w in ((1.232, (.044, 1.222), (.088, 1.192), .0070), (1.284, (.052, 1.276), (.108, 1.258), .0074), (1.334, (.040, 1.326), (.086, 1.334), .0066)): b.append(both(bar([(.006, y0), a, e], w, [(0, .9), (.4, .8), (1, .12)])))
    # and the thorns that break out of it: three to each side, the left side has grown further
    out = [((.108, 1.242), (.150, 1.236), (.196, 1.272), .0135, [(.40, 1, .026)]), ((.106, 1.298), (.152, 1.318), (.202, 1.390), .0145, [(.34, 1, .030), (.36, -1, .026)]), ((.070, 1.360), (.116, 1.386), (.158, 1.448), .0125, [(.42, -1, .024)]), ((.080, 1.166), (.112, 1.142), (.160, 1.138), .0110, [(.45, 1, .022)])]
    for s, k in ((-1, 1.), (1, .86)):
        for p0, p1, p2, w, q in out: p0 = np.array(p0); b.append(affinity.scale(spike([p0, p0 + (np.array(p1) - p0) * k, p0 + (np.array(p2) - p0) * k], w, q), s, 1, origin=(0, 0)))
    return unary_union(b), window
def thorn_chest():
    """An iron gate in two leaves, closed over his heart. Its bars are ribs, its lock is the broken crest."""
    top_ = curve([(.092, 1.262), (.080, 1.322), (.050, 1.366), (.0065, 1.414)]); side = np.array([(.0065, 1.120), (.060, 1.120), (.078, 1.128), (.090, 1.190)]); w_ = np.vstack([side, top_]); leaf = Polygon(np.vstack([w_, [(.0045, 1.414), (.0045, 1.120)]])).buffer(0)
    b = [LineString(w_).buffer(.0060, cap_style=2, join_style=2), bar([(.0085, 1.120), (.0085, 1.408)], .0078)]          # straight jambs and a pointed head: a church door
    for y0, a, e, w in ((1.176, (.044, 1.186), (.088, 1.172), .0086), (1.228, (.046, 1.246), (.092, 1.236), .0092), (1.318, (.044, 1.330), (.080, 1.312), .0090)): b.append(bar([(.010, y0), a, e], w, [(0, .8), (.5, 1.1), (1, .8)]))
    for x in (.034, .061):          # upright bars between them, each pair closing in a point
        b += [bar([(x, 1.124), (x, 1.176)], .0056), bar([(x, 1.186), (x + .003, 1.236)], .0056), bar([(x + .002, 1.244), (x, 1.318)], .0060)]
    b += [bar([(.034, 1.322), (.028, 1.350), (.011, 1.378)], .0060), bar([(.012, 1.330), (.030, 1.350), (.046, 1.366)], .0056)]
    leaf_b = both(unary_union(b)); out = []
    for s, k in ((1, 1.), (-1, .84)):          # his left leaf has grown further
        for p0, p1, p2, w, q in (((.088, 1.174), (.122, 1.160), (.156, 1.180), .0120, [(.42, 1, .022)]), ((.092, 1.238), (.130, 1.236), (.170, 1.276), .0135, [(.38, 1, .026)]), ((.084, 1.312), (.122, 1.326), (.166, 1.378), .0135, [(.36, -1, .026), (.40, 1, .022)]), ((.050, 1.366), (.084, 1.382), (.112, 1.418), .0110, [(.42, -1, .020)])):
            p0 = np.array(p0); out.append(affinity.scale(spike([p0, p0 + (np.array(p1) - p0) * k, p0 + (np.array(p2) - p0) * k], w, q), s, 1, origin=(0, 0)))
    c = affinity.translate(affinity.scale(crest(), .86, 1.03, origin=(0, 0)), 0, 1.272); hole = affinity.scale(Point(0, 1.272).buffer(.0670), .835, 1.); B = unary_union([unary_union([leaf_b] + out).difference(hole), c, hole.difference(affinity.scale(Point(0, 1.272).buffer(.0600), .835, 1.))]); up = lambda q: affinity.scale(q, 1.20, 1.0, origin=(0, 1.112)); return up(B), up(both(leaf))
def crest():
    """The crest of his house, ring, moon and bar, broken down the middle and pushed apart."""
    ring = Point(0, 0).buffer(.0600, 48).difference(Point(0, 0).buffer(.0490, 48)); moon = Point(-.006, 0).buffer(.037, 40).difference(Point(.013, .006).buffer(.0310, 40)); b_ = sbox(.006, -.033, .0145, .033); whole = unary_union([ring, moon, b_])
    cut_ = [(-.012, .08), (.006, .040), (-.008, .012), (.009, -.016), (-.006, -.044), (.010, -.08)]
    return unary_union([affinity.translate(whole.intersection(Polygon(cut_ + [(-.09, -.08), (-.09, .08)])), -.0105, -.004), affinity.translate(whole.intersection(Polygon(cut_ + [(.09, -.08), (.09, .08)])), .0105, .005)])

if __name__ == '__main__':
    import sys, cv2
    from body import bare, f32
    S = 900; W = 620; H0 = 1700; hx = lambda c: tuple(int(c[i:i + 2], 16) for i in (4, 2, 0)); X, Y = np.meshgrid((np.arange(W) - W / 2) / S, 1.80 - np.arange(H0) / S)
    body = np.min([bare(np.stack([X, Y, 0 * X + z], -1).astype(f32), 0.) for z in np.linspace(-.16, .16, 9)], 0)
    def fill(im, g, col):
        for q in getattr(g, 'geoms', [g]):
            if q.geom_type != 'Polygon' or q.is_empty: continue
            f = lambda r: np.round((np.array(r.coords) * [1, -1] + [W / 2 / S, 1.80]) * S * 16).astype(np.int32); cv2.fillPoly(im, [f(q.exterior)] + [f(r) for r in q.interiors], hx(col), cv2.LINE_AA, 4)
    def look(sign, white, back):
        C = dict(bg='c9b48a', skin='c98f5f', coat='e6e0d2', trou='9aa3ad', dark='39465a', cord='e6e0d2', glass='33455f', line='f2eddf', scarf='39465a') if white else dict(bg='c9b48a', skin='c98f5f', coat='26272c', trou='1f2025', dark='34363d', cord='8f95a0', glass='121317', line='b9bfca', scarf='4b2c3e')
        im = np.zeros((H0, W, 3), np.uint8); im[:] = hx(C['bg']); im[body < .012] = hx('15120f'); im[body < .008] = hx(C['coat']); k = body < .008; ax = np.abs(X)
        im[k & (Y < 1.03) & (ax < .26) & ~((ax > .25) & (Y > .85))] = hx(C['trou']); im[k & (Y < .43)] = hx(C['dark']); im[k & (ax > .22) & (Y < 1.20) & (Y > .84)] = hx(C['dark']); im[k & (ax > .25) & (Y < .92) & (Y > .7)] = hx(C['skin'])
        head = (X / .098) ** 2 + ((Y - 1.672) / .108) ** 2 < 1; im[(X / .102) ** 2 + ((Y - 1.672) / .112) ** 2 < 1] = hx('15120f'); im[head] = hx(C['coat'])
        for yb in (1.70, 1.655, 1.61): L = np.abs(Y - yb - .22 * X * (1 if yb != 1.655 else -1)) < .0022; im[L & head] = hx('15120f')
        fill(im, LineString(curve([(-.125, 1.462), (-.05, 1.520 if back else 1.455), (.05, 1.520 if back else 1.455), (.125, 1.462)])).buffer(.036).buffer(.004), '15120f'); fill(im, LineString(curve([(-.125, 1.462), (-.05, 1.520 if back else 1.455), (.05, 1.520 if back else 1.455), (.125, 1.462)])).buffer(.036), C['scarf'])
        for x0, x1, y in ((-.170, -.055, .925), (.060, .178, .880), (-.062, .068, .905)): h_ = Polygon([(x0, 1.05), (x1, 1.05), (x1 * 1.08, y + .035), ((x0 + x1) / 2 * 1.08, y), (x0 * 1.08, y + .035)]); fill(im, h_.buffer(.004), '15120f'); fill(im, h_, C['coat']); fill(im, rim(h_, .007), C['glass'] if white else C['line'])
        if back: [(fill(im, bar(q, w + .008, [(0, .7), (.8, 1.), (1, .8)]), '15120f'), fill(im, bar(q, w, [(0, .7), (.8, 1.), (1, .7)]), C['scarf'])) for q, w in (([(.075, 1.07), (.112, .86), (.100, .56)], .046), ([(.085, 1.07), (.150, .92), (.158, .72)], .038), ([(.02, 1.60), (.060, 1.53), (.075, 1.45)], .026), ([(.02, 1.60), (.030, 1.52), (.018, 1.42)], .026))]
        fill(im, sbox(-.146, 1.035, .146, 1.115), '15120f'); fill(im, sbox(-.142, 1.039, .142, 1.111), C['dark'])
        for x in np.arange(-.03, .031, .02): fill(im, unary_union([bar([(-.030, 1.045 + (x + .03) * 1.0), (.030, 1.055 + (x + .03) * 1.0)], .004), bar([(.030, 1.045 + (x + .03) * 1.0), (-.030, 1.055 + (x + .03) * 1.0)], .004)]), C['cord'])
        b, g = sign; fill(im, g, C['glass']); fill(im, b, C['line'])
        if not back:
            if white: eye = sbox(-.066, 1.622, .066, 1.672)
            else: eye = sbox(-.066, 1.622, .066, 1.672)
            fill(im, eye.buffer(.004), '15120f'); fill(im, eye, C['skin']); [fill(im, bar([(s * .018, 1.650), (s * .034, 1.654), (s * .052, 1.650)], .006), '15120f') for s in (1, -1)]; fill(im, bar([(-.074, 1.690), (0, 1.700), (.074, 1.690)], .032), C['line'] if not white else C['glass'])
        else: [fill(im, bar(q, w, [(0, .7), (.8, 1.), (1, .5)]), C['scarf']) for q, w in (([(.085, 1.47), (.135, 1.32), (.150, 1.05)], .040), ([(.060, 1.48), (.175, 1.38), (.205, 1.20)], .032))][:0]
        for s in (1, -1):
            for y in (.12, .18, .24, .30, .36): fill(im, bar([(s * (.115 + .02 * (.4 - y)), y), (s * (.195 + .01 * (.4 - y)), y + .035)], .004), C['cord'])
        return im
    out = np.hstack([look(heron_back(), True, True), look(heron_chest(), True, False), look(thorn_back(), False, True), look(thorn_chest(), False, False)]); small = cv2.resize(out, None, fx=.24, fy=.24, interpolation=cv2.INTER_AREA); cv2.imwrite(sys.argv[1], out[60:1000]); cv2.imwrite(sys.argv[1].replace('.png', '_small.png'), small)
