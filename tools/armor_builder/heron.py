"""Armor 3, one cut in two skins: a shinobi's, close and quiet, with the carving of a cathedral on it.
Heron: white, a round window on his back that is also a bird. Thorn: black, a pointed window whose middle bar is a spine.
Fit: short and tight. The cloth is wound round his head and lies low round his neck; nothing hangs behind him but the ends of his sash.
The signs themselves are drawn in signs.py. The mask (piece "mask") can be pulled down.

    python heron.py          both
    python heron.py thorn    one of them
"""
from bare import *
import signs, footwear
from shapely import affinity
from signs import lancet, bar, both, rim, slats, join, spike
from head import head as skull_
WRS = lambda p: (mirror(p) - E.astype(f32)) @ U.astype(f32)
# ---------- the jacket: a narrow waist, and flat enough on chest and back to carry a sign ----------
JY = [1.02, 1.07, 1.12, 1.20, 1.29, 1.37, 1.43, 1.48]; JW = PI(JY, [.156, .147, .145, .162, .184, .191, .172, .120]); JD = PI(JY, [.122, .113, .110, .116, .125, .125, .112, .092])
def body_(p): y = np.clip(p[..., 1], JY[0], JY[-1]); return smin(tube(p, JW(y).astype(f32), JD(y).astype(f32), -.004), trunk(mirror(p)) - .0115, .03)
QUILT = lambda p: .0019 * (np.abs(np.sin((WIDE(np.abs(p[..., 0])) + .10 * p[..., 1]) * np.pi / .021)) ** .6) * (np.abs(p[..., 0]) < .20)          # padded in narrow channels
def folds(p): t = WRS(p); a = np.arctan2(p[..., 2], np.abs(p[..., 0]) - .25); return .0030 * np.sin(t * 70 + 2.2 * np.sin(a * 2)) * ss(-.15, -.04, t) * (np.abs(p[..., 0]) > .19)
def jacket(p): return smin(body_(p), arm(mirror(p)) - .0125 - .006 * ss(-.13, .0, WRS(p)), .034) - folds(p) - QUILT(p)
# ---------- the hood: one soft cloth, low over the brow, falling in a few deep folds from the nape into the scarf. No beak ----------
HB = [1.42, 1.46, 1.50, 1.54, 1.58, 1.62, 1.67]
def headcloth(p, plain=False):
    y = p[..., 1]; x = p[..., 0]; z = p[..., 2]; yc = np.clip(y, 1.42, 1.67); W_ = np.interp(yc, HB, [.086, .087, .0885, .0890, .0910, .0945, .0985]).astype(f32); D_ = np.interp(yc, HB, [.084, .087, .0940, .1040, .1130, .1180, .1195]).astype(f32); Z_ = np.interp(yc, HB, [.000, -.002, -.004, -.004, .000, .002, .000]).astype(f32)
    d = np.maximum(tube(p, W_, D_, Z_), y - 1.676); d = smin(d, smin(ell(p, (0, 1.668, .004), (.0985, .0985, .1190)), ell(p, (0, 1.655, -.078), (.066, .070, .064)), .045), .026)
    d = smin(d, cap(mirror(p), (0, 1.7120, .094), (.052, 1.692, .078), .0165, .0120), .024)                                       # the edge is folded back once and lies low and soft over his brow
    if plain: return d
    a = np.arctan2(x, z + .02); b = np.abs(a); low = ss(1.725, 1.590, y) * ss(.60, 1.20, b); q = b * 3.3 + 1.0 * np.sin(y * 15 + (x > 0) * 1.3) + (x > 0) * .7; deep = np.abs(np.sin(q)) ** .55 - .55
    sag = .0085 * ss(1.9, 2.8, b) * (np.exp(-((y - 1.572 + .05 * (np.pi - b)) / .020) ** 2) - .8 * np.exp(-((y - 1.534 + .05 * (np.pi - b)) / .012) ** 2))                     # its own weight makes it slump at the nape
    return d - .0170 * low * deep - sag - .0018 * np.sin(a * 6 + y * 45) * ss(1.70, 1.74, y)
OW = PI([1.40, 1.500, 1.530, 1.565, 1.605, 1.645, 1.678, 1.697, 1.75], [-.04, .006, .036, .053, .0600, .0610, .053, .022, -.03])
hole = lambda p: np.maximum(np.abs(p[..., 0]) - OW(np.clip(p[..., 1], 1.40, 1.75)).astype(f32), .012 - p[..., 2])
def headw(v): h = ss(1.485, 1.560, v[:, 1] + .10 * np.maximum(v[:, 2], 0)); w = weights(v); w = {k: q * (1 - h) for k, q in w.items()}; w['head'] = w.get('head', 0) + h * .92; w['neck'] = w.get('neck', 0) + h * .08; return w
def face_(p): return smin(np.maximum(skull_(p), 1.50 - p[..., 1]), ell(p, (0, 1.539, .070), (.037, .033, .046)), .022)          # with room for an open mouth
# ---------- the cowl: the rest of the same long cloth, twice round his neck ----------
def cowl(p):
    a = np.arctan2(p[..., 0] / 1.15, p[..., 2] - .004); res = 9.
    for k, (R1, R2, yb, tilt, lean, r) in enumerate(((.106, .100, 1.484, .016, .012, .0245), (.121, .114, 1.461, .010, -.022, .0225))):
        rr = np.hypot(p[..., 0] / (R1 / .1), (p[..., 2] - .004) / (R2 / .1)) - .1; yc = yb - tilt * np.cos(a) + lean * np.sin(a) - .010 * k * np.cos(a * 2); u = p[..., 1] - yc; ph = np.arctan2(u, rr); q = ph * 2.5 + a * (2.6 if k else -2.2) + 1.1 * np.sin(a * 2 + k) + 2 * k
        d = np.sqrt((rr + .34 * u) ** 2 + (u * .90) ** 2) - r - .0085 * (np.abs(np.sin(q)) ** .8 - .5) - .0035 * np.sin(a * 4 + 2 * k); res = smin(res, d, .004) if k else d
    return res.astype(f32)
def cowlw(v): c = ss(1.50, 1.42, v[:, 1]); return {'chest': .55 + .45 * c, 'neck': .45 * (1 - c)}
def hang_short(p, more=0.):
    y = np.clip(p[..., 1], .80, 1.10); W_ = np.interp(y, [.80, .92, 1.03, 1.10], [.222, .199, .170, .158]).astype(f32); D_ = np.interp(y, [.80, .92, 1.03, 1.10], [.176, .158, .134, .122]).astype(f32); return tube(p, W_ + more, D_ + more, -.010)
SKA = lambda p: np.arctan2(p[..., 0] / 1.28, p[..., 2] + .010)

def make(style):
    dark = style == 'thorn'
    COLS = dict(BARE, coat3='26272c', under3='33353d', trou='1d1e23', belt3='33353d', wind3='2b2c32', scarf3='46293a', line3='a9afba', glass3='0e0f12', cord3='5b5f6a', sole3='15151a', boot3='2a2b32', dim='0d0e10', mask3='474b55', fold3='0f1013', lace3='8b909c') if dark else \
        dict(BARE, coat3='e6e0d2', under3='3f4957', trou='434b57', belt3='353f4d', wind3='e6e0d2', scarf3='434f60', line3='f1ecdd', glass3='2c3a50', cord3='d9d2c0', sole3='2b3340', boot3='e2dccf', dim='2b3340', mask3='353f4d', fold3='6b6f74', lace3='353f4d')
    start(COLS, ['coat3', 'under3', 'trou', 'belt3', 'wind3', 'scarf3', 'boot3', 'dim'] + ([] if dark else ['mask3']))
    # ---- legs: wide at the thigh, tied under the knee, boots with a split toe ----
    tr = baggy('trou', [(.40, .010), (.432, .013), (.462, .040), (.52, .056), (.62, .060), (.76, .050), (.90, .028), (1.05, .006)], .405, .0110); footwear.tabi('boot3', 'sole3', 'cord3', .392, 0. if dark else 1.3)
    v, F = mc(lambda p: np.maximum(np.abs(leg(mirror(p)) - .0215) - .0052, np.minimum(np.abs(p[..., 1] - .431), np.abs(p[..., 1] - .441)) - .0046).astype(f32), (-.27, .41, -.13), (.27, .46, .13), .0026, 6000); add('softkneecord', v, F, 'cord3', weights)
    # ---- short skirts of the jacket: three broad panels with a pointed end, longer on his right ----
    P_ = [((-1.10, .50), .885, .0), ((1.10, .50), .925, .0), ((np.pi, .66), .905, .0085), ((0., .46), .835, .0085)]
    def panels(p, k):
        a = SKA(p); y = p[..., 1]; (a0, hw), tip, more = P_[k]; da = (a - a0 + np.pi) % (2 * np.pi) - np.pi; return np.maximum.reduce([(np.abs(da) - hw) * .19, tip + .040 * (np.abs(da) / hw) - y, y - 1.075])
    for k in range(4):
        cloth('softskirt', lambda p, k=k: hang_short(p, P_[k][2]), lambda p, k=k: panels(p, k), .0062, (-.29, .85, -.24), (.29, 1.09, .23), .0034, 7000, 'coat3', tail_weights)
        r = lambda p, k=k: np.maximum.reduce([np.abs(hang_short(p, P_[k][2]) + .001) - .0062, np.abs(panels(p, k) + .0055) - .0050, p[..., 1] - 1.06]).astype(f32); v, F = mc(r, (-.29, .85, -.24), (.29, 1.09, .23), .0029, 5000); add('softskirtrim', v, F, 'cord3' if dark else 'glass3', tail_weights)
    # ---- jacket and the sleeves under it ----
    def cut(p): x = np.abs(p[..., 0]); on = x > .20; return np.maximum.reduce([np.where(on, WRS(p) + .018 + .012 * np.sin(np.arctan2(p[..., 2], x - .28)), -9.), np.where(on, -9., 1.045 - p[..., 1]), p[..., 1] - 1.480])
    cloth('softcoat', jacket, cut, .0075, (-.42, 1.03, -.19), (.42, 1.49, .19), .0033, 24000, 'coat3')
    cloth('sleevearm', lambda p: arm(mirror(p)) - .0085 - .0030 * ((WRS(p) / .026 + np.arctan2(p[..., 2], np.abs(p[..., 0]) - .3) / (2 * np.pi)) % 1.), lambda p: np.maximum.reduce([WRS(p) - .206, -.045 - WRS(p), .2 - np.abs(p[..., 0])]), .006, (-.42, .90, -.09), (.42, 1.26, .09), .0029, 13000, 'under3')
    # ---- the signs, carved: a dark ground, and the bars of the window on it ----
    for (b, g), where, lo, hi in (((signs.thorn_back if dark else signs.heron_back)(), on_back, (-.22, 1.09, -.19), (.22, 1.48, -.02)), ((signs.thorn_chest if dark else signs.heron_chest)(), on_chest, (-.20, 1.10, .02), (.20, 1.45, .19))):
        carve('softglass', g, 'glass3', where, body_, .0, .0026, lo, hi, .0029, 9000)
        carve('cd_relief', b, 'line3', where, body_, .0010, .0088 if dark else .0078, lo, hi, .0021, 30000)
    # ---- waist: a broad band, laced behind like a corset, with a cord round it ----
    waist = lambda p: smin(body_(p) - .0010, hang_short(p, .003), .01); BY = lambda p: p[..., 1] - 1.086
    band = lambda p: np.maximum(np.abs(waist(p) - .0058 + .0016 * np.abs(np.sin(BY(p) * np.pi / .017))) - .0062, np.abs(BY(p)) - .0400).astype(f32); v, F = mc(band, (-.23, 1.03, -.19), (.23, 1.14, .19), .0028, 11000); add('belt', v, F, 'belt3', belt_weights)
    lace = unary_union([bar([(-.030 * s, y), (.030 * s, y + .0135)], .0052) for y in np.arange(1.050, 1.112, .0135) for s in (1, -1)] + [bar([(s * .036, 1.048), (s * .036, 1.124)], .0060) for s in (1, -1)]); carve('beltlace', lace, 'line3', on_back, lambda p: waist(p) - .0120, -.001, .0046, (-.06, 1.03, -.19), (.06, 1.14, -.08), .0022, 7000, belt_weights)
    rope = lambda p: (np.hypot(waist(p) - .0148, BY(p) - .004) - .0056 - .0010 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 60 + BY(p) * 400)).astype(f32); v, F = mc(lambda p: np.maximum(rope(p), np.where(p[..., 2] < 0, .046 - np.abs(p[..., 0]), -9.)).astype(f32), (-.23, 1.06, -.19), (.23, 1.12, .19), .0024, 13000); add('rope', v, F, 'cord3', belt_weights)
    # the sash is tied over his right hip; two long worn ends fall from the knot
    KN = np.array([-.098, 1.082, 0.]); KN[2] = float(march(lambda q: waist(q), np.array([[KN[0], KN[1], 0.]]), np.array([[0, 0, -1.]]), .3, .018)[0, 2])
    v, F = mc(lambda p: np.minimum.reduce([ell(p, KN, (.020, .023, .015)), ell(p, KN + (-.026, .010, .004), (.024, .014, .012)), ell(p, KN + (.024, .012, -.002), (.022, .013, .011))]) - .0016 * np.sin(p[..., 1] * 420 + p[..., 0] * 200), KN - .06, KN + .06, .0025, 2600); add('softsash', v, F, 'scarf3', one('hips'))
    face2 = lambda q: np.array([q[0] * .9, .05, -.16 + min(0, q[2] + .10)])
    strap('softsash', [KN + (.002, -.010, -.006), KN + (.010, -.110, -.050), KN + (.004, -.260, -.082), KN + (.022, -.420, -.092), KN + (.012, -.560, -.090)], frayed(.50, .066, .060, 3 + dark), .0040, 'scarf3', tail_weights, face2, .0022)
    strap('softsash', [KN + (-.012, -.008, -.004), KN + (-.036, -.090, -.040), KN + (-.050, -.200, -.062), KN + (-.046, -.340, -.070)], frayed(.285, .052, .050, 8 + dark), .0040, 'scarf3', tail_weights, face2, .0022)
    # ---- behind him: Thorn drags the end of his spine, in lacquer. Heron has three narrow tail feathers ----
    TZ = lambda y: -np.interp(y, [.55, .80, .92, 1.03, 1.10], [.214, .200, .186, .160, .146]); back_ = lambda q: np.array([0, .10, -1.])
    if dark:
        for i in range(8):
            y = 1.030 - .058 * i + .0012 * i * i; k = 1.0 - .085 * i; V_ = Polygon([(0, .050 * k + .012), (-.017 * k, .028 * k), (-.040 * k, .036 * k), (-.026 * k, .006 * k), (-.018 * k, -.010), (.018 * k, -.010), (.026 * k, .006 * k), (.040 * k, .036 * k), (.017 * k, .028 * k)]); z = TZ(y); pth = [(0, y + .012, z + .008), (0, y - .015, z - .002), (0, y - .070, TZ(y - .070) - .006)]
            strap('spinetail', pth, affinity.translate(V_, 0, .010), .0070, 'mask3', tail_weights, back_); strap('cd_spinetail', [np.array(q) + (0, 0, -.0045) for q in pth], affinity.translate(bar([(0, -.004), (0, .042 * k + .010)], .0072 * k), 0, .010), .0030, 'line3', tail_weights, back_)
        strap('spinetail', [(0, .640, TZ(.64)), (0, .60, TZ(.6) - .002), (0, .545, TZ(.55) - .004)], lancet((0, .0), (0, .088), .020, .3, .6), .0070, 'line3', tail_weights, back_)
    else:
        for x, y1, w_, dz in ((-.038, .700, .050, 0.), (.040, .650, .050, .0), (0, .590, .054, -.0090)):
            ln = 1.040 - y1; pth = [(x, 1.040, TZ(1.04) + dz), (x * 1.15, .92, TZ(.92) - .004 + dz), (x * 1.35, .80, TZ(.80) + dz), (x * 1.5, y1 - .02, TZ(y1) + dz)]; g = unary_union([lancet((0, .0), (0, ln), w_, .72, .72)]); strap('softtail', pth, g, .0046, 'coat3', tail_weights, back_); strap('cd_tail', [np.array(q) + (0, 0, -.0034) for q in pth], unary_union([rim(g, .0048), bar([(0, .05), (0, ln * .88)], .0050)] + [bar([(0, t), (s * .017, t - .034)], .0030) for t in np.arange(.12, ln * .86, .040) for s in (1, -1)]), .0020, 'glass3', tail_weights, back_)
    for s in (1, -1):          # pleats, pressed once and slept in often
        PL = [([(.020, x0 * .05), (.170, (x0 + d) * .05), (.330, (x0 + d * 1.6) * .05), (.440, (x0 + d * 1.2) * .05)], k) for x0, d, k in ((-.55, .10, 1.), (.05, .16, 1.15), (.62, .10, .9), (2.55, -.12, 1.), (3.15, -.06, 1.1), (3.75, .10, .9))]; ink('cd_pleat', PL, .0062, 'fold3' if dark else 'glass3', on_limb(s, HIP, K, tr), weights, .0030, limb_axis(s, HIP, K), .05)
    # ---- the sign climbs the back of the hood ----
    if dark: hb_ = unary_union([signs.vertebra(y, k) for y, k in zip((1.560, 1.592, 1.624, 1.655, 1.684, 1.710), (1.15, 1.2, 1.15, 1.0, .85, .65))] + [both(spike([(.006, y), (.026, y + .012), (.046, y + .036)], .0062)) for y in (1.592, 1.624, 1.655)]); hg = hb_.buffer(.0036)
    else: hb_, hg = join(slats([((0, 1.560), (x, y), .034) for x, y in ((-.046, 1.668), (.046, 1.668), (-.024, 1.700), (.024, 1.700))] + [((0, 1.552), (0, 1.728), .034)], .0046))
    on_hood = lambda p: (-p[..., 0] + 9 * (p[..., 2] > -.02), p[..., 1]); carve('softhoodsign', hg, 'glass3', on_hood, headcloth, .0, .0026, (-.10, 1.53, -.19), (.10, 1.76, -.01), .0027, 5000, headw); carve('cd_hoodsign', hb_, 'line3', on_hood, headcloth, .0010, .0062, (-.10, 1.53, -.19), (.10, 1.76, -.01), .0021, 10000, headw)
    # ---- head: hood, scarf, sign at the brow, mask ----
    hcut = lambda p: np.maximum(1.440 - p[..., 1], -hole(p)); cloth('softhead', headcloth, hcut, .0070, (-.14, 1.43, -.19), (.14, 1.79, .16), .0029, 26000, 'wind3' if dark else 'belt3', headw)
    cloth('softheadin', lambda p: headcloth(p, True) + .0060, lambda p: np.maximum(1.45 - p[..., 1], -hole(p) + .002), .0036, (-.13, 1.44, -.18), (.13, 1.78, .15), .0040, 9000, 'dim', headw)
    hem = lambda p: np.maximum.reduce([np.abs(headcloth(p, True) + .0015) - .0062, np.abs(hole(p) - .0065) - .0075, .004 - p[..., 2], 1.50 - p[..., 1]]).astype(f32); v, F = mc(hem, (-.10, 1.48, .0), (.10, 1.74, .16), .0026, 8000); add('softhem', v, F, 'wind3', headw)
    v, F = mc(cowl, (-.17, 1.38, -.17), (.17, 1.56, .16), .0031, 22000); add('softcowl', v, F, 'scarf3', cowlw)
    # the scarf ends: long, torn, both behind his right shoulder, so his back stays open
    drop = lambda v: (lambda c, k: {'chest': c * (1 - k), 'spine': (1 - c) * .5 * (1 - k), 'hips': (1 - c) * .5 * (1 - k), 'hair2': k})(ss(1.10, 1.34, v[:, 1]), .22 * ss(1.40, 1.05, v[:, 1])); SK_ = np.array([-.118, 1.474, -.092]); away = lambda q: np.array([-.55, .05, -.85])
    v, F = mc(lambda p: ell(p, SK_ + (0, 0, .004), (.026, .021, .019)) - .0018 * np.sin(p[..., 0] * 300 + p[..., 1] * 260), SK_ - .05, SK_ + .05, .0026, 1600); add('softcowl', v, F, 'scarf3', cowlw)
    strap('softscarf', [SK_ + (-.004, -.008, -.006), SK_ + (-.052, -.090, -.030), SK_ + (-.074, -.240, -.044), SK_ + (-.060, -.420, -.060), SK_ + (-.076, -.620, -.066)], frayed(.55, .050, .070, 14 + dark), .0040, 'scarf3', drop, away, .0024)
    strap('softscarf', [SK_ + (.002, -.010, -.008), SK_ + (-.036, -.080, -.036), SK_ + (-.052, -.170, -.050), SK_ + (-.046, -.300, -.058)], frayed(.23, .040, .050, 21 + dark), .0040, 'scarf3', drop, away, .0024)
    brow = lambda p: (np.arctan2(p[..., 0], p[..., 2] - .004) * .106, p[..., 1]); hb = lambda p: headcloth(p, True)
    if dark: g = unary_union([spike([(-.052, 1.700), (-.01, 1.706), (.050, 1.702)], .0085)] + [spike([(x, 1.703), (x + l * .4, 1.703 + h * .5), (x + l, 1.703 + h)], .0085) for x, h, l in ((-.030, .017, -.007), (-.012, .026, -.003), (.006, .038, .004), (.024, .022, .009))]); carve('browmark', g, 'line3', brow, hb, .0045, .0056, (-.12, 1.66, .0), (.12, 1.79, .17), .0019, 7000, one('head'), 1.6)          # a bramble at the brow, not a crown
    else: b, g = join(slats([((s * .010, 1.710), (s * .060, 1.706 + dy), .012) for s in (1, -1) for dy in (-.006, .007)], .0026), signs.rose(0, 1.711, .0170, 6, .0036, 0, .0)); carve('browground', g, 'glass3', brow, hb, .0040, .0030, (-.12, 1.66, .0), (.12, 1.77, .17), .0022, 4000, one('head'), 2.5); carve('cd_browmark', b, 'line3', brow, hb, .0050, .0046, (-.12, 1.66, .0), (.12, 1.77, .17), .0017, 8000, one('head'), 1.4)
    if dark:         # black iron, with the pointed slits of a church window to breathe through
        top = lambda p: 1.609 + .013 * np.cos(np.clip(np.arctan2(p[..., 0], p[..., 2]) * 2.2, -1.5, 1.5)); fm = lambda p: face_(p) - .0095 - .0060 * np.exp(-(p[..., 0] / .010) ** 2) * ss(1.60, 1.54, p[..., 1])
        slit = Flat(both(unary_union([lancet((.012 + .004 * i, 1.578 - .017 * i), (.052 - .006 * i, 1.596 - .013 * i), .0068, .5, .5) for i in range(3)])))
        shape_ = lambda p: np.maximum.reduce([np.abs(fm(p)) - .0032, p[..., 1] - top(p), 1.500 - p[..., 1], .050 - p[..., 2]]); v, F = mc(lambda p: np.maximum(shape_(p), -slit(p[..., 0], p[..., 1])).astype(f32), (-.09, 1.49, .0), (.09, 1.66, .15), .0021, 15000); add('maskplate@mask', v, F, 'mask3', one('head'))
        v, F = mc(lambda p: np.maximum.reduce([np.abs(fm(p) + .0060) - .0014, p[..., 1] - top(p) + .006, 1.505 - p[..., 1], .052 - p[..., 2]]).astype(f32), (-.09, 1.49, .0), (.09, 1.66, .15), .0026, 5000); add('softmaskin@mask', v, F, 'dim', one('head'))
        v, F = mc(lambda p: np.maximum.reduce([np.abs(fm(p) - .0010) - .0044, np.abs(p[..., 1] - top(p) + .0010) - .0030, .050 - p[..., 2], hole(p) + .0050]).astype(f32), (-.09, 1.60, .0), (.09, 1.66, .15), .0020, 5000); add('maskrim@mask', v, F, 'line3', one('head'))
    else:            # cloth, drawn over his nose in pleats
        top = lambda p: 1.611 + .011 * np.cos(np.clip(np.arctan2(p[..., 0], p[..., 2]) * 2.2, -1.5, 1.5)) + .05 * p[..., 0]; fm = lambda p: face_(p) - .0082 - .0042 * ((((p[..., 1] - .55 * np.abs(p[..., 0]) + .10 * p[..., 0]) / .021)) % 1.)
        cloth('softmask@mask', fm, lambda p: np.maximum.reduce([p[..., 1] - top(p), 1.495 - p[..., 1], .050 - p[..., 2]]), .0045, (-.09, 1.48, .0), (.09, 1.66, .15), .0023, 13000, 'mask3', one('head'))
    # hair: one lock has come out of the cloth at his left temple
    many('lock', [lock([(.036 - .004 * j, 1.686, .100), (.047 - .004 * j, 1.662, .104 + .002 * j), (.0530 - .003 * j, 1.630, .096 + .003 * j), (.0535 - .002 * j, 1.600 + .008 * j, .094)], .0042 - .0010 * j, .6, 14, 6) for j in range(3)], 'hair', one('head'))
    # ---- left shoulder: plates in three layers. Heron: a folded wing. Thorn: iron arches with thorns ----
    sh_ = lambda p: np.minimum(arm(mirror(p)) - .0125, body_(p) + .004); lo, hi = (.09, 1.12, -.17), (.38, 1.55, .17)
    w3 = lambda v: (lambda k: {'upperarmL': k, 'shoulderL': (1 - k) * .6, 'chest': (1 - k) * .4})(ss(-.075, .010, (np.asarray(v, float) - S) @ D))
    for i in (2, 1, 0):
        if dark: t0 = .024 + .058 * i; hw = .112 - .008 * i; tp = -.078 if i == 0 else t0 - .034; g = Polygon([(-hw, tp), (hw, tp)] + [(x * hw, t0 + .062 - .062 * abs(x) ** 1.35) for x in np.linspace(1, -1, 41)]).buffer(0); b = unary_union([rim(g, .0060), bar([(0, tp + .01), (0, t0 + .058)], .0066)] + [bar([(0, t0 - .012), (s * .040, t0 + .006), (s * .072, t0 + .006)], .0050) for s in (1, -1)])
        else: n = 5 - (i == 1); b, g = slats([((x * .50, -.066 + .036 * i), (x * 1.12, .060 + .058 * i - .24 * abs(x)), .050) for x in sorted(np.linspace(-.094, .094, n), key=lambda x: -abs(x))], .0048)
        on = on_arm(1, np.pi * .5); carve('pauldron', g, 'under3' if dark else 'coat3', on, sh_, .0070 + .0095 * (2 - i), .0055, lo, hi, .0027, 9000, w3, 2.0); carve('cd_pauldron', b, 'line3' if dark else 'glass3', on, sh_, .0112 + .0095 * (2 - i), .0048, lo, hi, .0021, 9000, w3)
    if dark: sp_ = on_limb(1, S, E, lambda p: sh_(p) - .026); many('thorns', [lock([sp_(np.array([[t, a * .05]]), .0)[0], sp_(np.array([[t - .006, a * .05]]), .034 * k)[0], sp_(np.array([[t - .040 * k, a * .05]]), .068 * k)[0]], .0098, 1., 10, 7) for t, a, k in ((.004, 1.57, 1.), (.018, .85, .72), (.018, 2.30, .72), (.062, 1.57, .74))], 'line3', w3)
    # ---- right shoulder: nothing but mail, drawn as a lattice ----
    mj = on_limb(-1, S, E, jacket); area = Polygon([(-.012, x) for x in np.linspace(-.015, .150, 12)] + [(.112 + .034 * np.sin((x + .015) / .165 * np.pi), x) for x in np.linspace(.150, -.015, 24)]).buffer(0)
    shape('cd_mail', unary_union([rim(area, .0040)] + [bar([(-.05 + c, -.03), (.13 + c, -.03 + d * .20)] if d > 0 else [(-.05 + c, .17), (.13 + c, -.03)], .0024) for c in np.arange(-.20, .20, .0215) for d in (1, -1)]).intersection(area), 'cord3' if dark else 'under3', mj, weights, .0022, .008, limb_axis(-1, S, E))
    # ---- forearms: one long pointed guard outside, laced across the inside ----
    ab = lambda p: arm(mirror(p)) - .0105
    for s in (1, -1):
        lo, hi = ((.24, .90, -.09), (.43, 1.24, .09)); lo, hi = (lo, hi) if s > 0 else ((-hi[0], lo[1], lo[2]), (-lo[0], hi[1], hi[2]))
        if dark: g = lancet((0, .200), (0, -.010), .078, .55, .62); b = unary_union([rim(g, .0056), bar([(0, .196), (0, .010)], .0075)] + [bar([(0, t), (k * .018, t - .012), (k * .036, t - .034)], .0050) for t in (.070, .104, .138, .172) for k in (1, -1)])
        else: b, g = slats([((0, .198), (-.020, .030), .034), ((0, .198), (.020, .030), .034), ((0, .200), (0, -.012), .038)], .0046)
        on = on_forearm(s, np.pi * .40); carve('bracer', g, 'glass3', on, ab, .0010, .0050, lo, hi, .0026, 6000, weights, 2.); carve('cd_bracer', b, 'line3', on, ab, .0048, .0046, lo, hi, .0020, 9000)
        X_ = unary_union([bar([(-.024 * k, t), (.024 * k, t + .022)], .0044) for t in np.arange(.036, .176, .0225) for k in (1, -1)]); carve('sd_lace', X_, 'cord3', on_forearm(s, np.pi * 1.40), ab, .0010, .0040, lo, hi, .0021, 7000)
    # ---- flanks: the lattice of a paper door, sewn; and a dark hem on the sleeves ----
    pj = around(body_, R=.17, z0=0., r0=.34); fl = Polygon([(.196, 1.128), (.318, 1.128), (.300, 1.215), (.262, 1.272), (.215, 1.215)]); grid = unary_union([bar([(.16, y), (.36, y + d * .115)], .0030) for y in np.arange(1.00, 1.42, .0225) for d in (1, -1)] + [bar([(u, 1.10), (u, 1.30)], .0026) for u in np.arange(.196, .330, .0196)]).intersection(fl); grid = unary_union([grid, rim(fl, .0050)])
    shape('cd_flank', both(grid), 'line3' if dark else 'glass3', pj, belt_weights, .0030, .008)
    hemb = lambda p: np.maximum.reduce([np.abs(jacket(p) + .001) - .0068, np.abs(WRS(p) + .030 + .012 * np.sin(np.arctan2(p[..., 2], np.abs(p[..., 0]) - .28))) - .0095, .2 - np.abs(p[..., 0])]).astype(f32); v, F = mc(hemb, (-.36, 1.10, -.12), (.36, 1.30, .12), .0029, 7000); add('softsleevehem', v, F, 'cord3' if dark else 'belt3', weights)
    # ---- his right thigh carries the sign once more, falling away downward ----
    def on_thigh(p): m = p * np.array([-1, 1, 1], f32); y = p[..., 1]; a = np.arctan2(m[..., 0] - np.interp(y, [.45, .95], [.135, .095]).astype(f32), m[..., 2]) - 1.30; return a * .095, y
    if dark: b = unary_union([spike([(.010, .945), (-.012, .860), (.012, .770), (-.004, .640), (.010, .545)], .0125, [(.12, 1, .030), (.26, -1, .034), (.42, 1, .036), (.58, -1, .032), (.72, 1, .026)])]); g = b.buffer(.0040)
    else: b, g = join(slats([((0, y), (x, y - .115), .036) for x, y in ((-.026, .660), (.024, .700), (-.024, .750), (.022, .795), (-.014, .850), (.004, .900))], .0052))
    lo, hi = (-.30, .50, -.17), (-.10, .99, .18); carve('softthigh', g, 'glass3', on_thigh, tr, .0, .0022, lo, hi, .0032, 6000, weights); carve('cd_thigh', b, 'line3', on_thigh, tr, .0008, .0058, lo, hi, .0025, 9000, weights)
    # ---- shins: a small blade of the same kind on the boot, and cords ----
    for s in (1, -1):
        lo, hi = ((.09, .10, .0), (.25, .47, .13)); lo, hi = (lo, hi) if s > 0 else ((-hi[0], lo[1], lo[2]), (-lo[0], hi[1], hi[2])); on = on_shin(s, .1)
        if dark: g = lancet((0, .130), (0, .422), .074, .62, .55); b = unary_union([rim(g, .0052), bar([(0, .136), (0, .412)], .0070)] + [bar([(0, y), (k * .017, y + .012), (k * .034, y + .036)], .0048) for y in (.190, .235, .280, .325) for k in (1, -1)])
        else: b, g = slats([((0, .142), (-.018, .388), .036), ((0, .142), (.018, .388), .036), ((0, .134), (0, .420), .040)], .0046)
        carve('greave', g, 'glass3', on, footwear.shod, .0020, .0052, lo, hi, .0027, 6000, weights, 2.); carve('cd_greave', b, 'line3', on, footwear.shod, .0060, .0046, lo, hi, .0021, 9000)
    turns = lambda p: np.where(p[..., 1] > .116, np.minimum.reduce([np.abs(((p[..., 1] - .018 - k * .050 * (footwear.SHINC(mirror(p)) - .1)) / .0785397 % 1.) - .5) * .0785 for k in (1, -1)]), 9.); ring_ = lambda p: np.minimum.reduce([np.abs(p[..., 1] - y0 - .004 * np.sin(footwear.SHINC(mirror(p)))) for y0 in (.108, .120)])          # wound crosswise, and it meets itself behind the calf
    cords = lambda p: np.maximum.reduce([np.abs(footwear.shod(p) - .0030) - .0036, np.minimum(np.maximum(turns(p) * .85, (.66 - np.abs(footwear.SHINC(mirror(p)) - .1)) * .05), ring_(p)) - .0040, p[..., 1] - .372]).astype(f32); v, F = mc(cords, (-.27, .09, -.13), (.27, .39, .13), .0025, 17000); add('softbootcord', v, F, 'lace3', weights)
    # ---- the panels before and behind him end in the same sign ----
    for k, (c0, tip) in ((3, (0., .835)), (2, (np.pi, .905))):
        w_ = lambda p, c0=c0: ((((SKA(p) - c0 + np.pi) % (2 * np.pi)) - np.pi) * .17 * (1 if c0 == 0. else -1), p[..., 1]); bs = lambda p, k=k: hang_short(p, P_[k][2])
        if dark: b = unary_union([spike([(0, 1.045), (0, .95), (0, tip + .022)], .0115)] + [spike([(0, tip + y), (x * .5, tip + y + .004), (x, tip + y + u)], .0075) for y, x, u in ((.060, .036, .026), (.060, -.036, .026), (.095, .046, .034), (.095, -.046, .034))]); g = b.buffer(.0035)
        else: b, g = join(slats([((0, tip + .135), (x, tip + .050), .030) for x in (-.034, .034)] + [((0, tip + .140), (0, tip + .026), .034)], .0050))
        lo, hi = ((-.11, tip, .0), (.11, 1.05, .23)) if c0 == 0. else ((-.11, tip, -.24), (.11, 1.05, .0)); carve('softskirtsign', g, 'glass3', w_, bs, .0, .0022, lo, hi, .0030, 3500, tail_weights); carve('cd_skirtsign', b, 'line3', w_, bs, .0010, .0052, lo, hi, .0023, 6000, tail_weights)
    # ---- drawing ----
    hp = lambda uy, off: (lambda th: march(headcloth, np.stack([0 * th, 1.655 + 0 * th, 0 * th], 1), np.stack([np.sin(th) * np.cos(uy[:, 1]), np.sin(uy[:, 1]), np.cos(th) * np.cos(uy[:, 1])], 1), .20, off))(uy[:, 0])
    HF = [([(2.95, .30), (2.45, .62), (1.70, .80), (.95, .78)], 1.), ([(-2.95, .32), (-2.50, .55), (-1.90, .66), (-1.30, .60)], .9), ([(3.10, .42), (3.00, .85), (2.40, 1.20)], .8), ([(2.85, .16), (2.35, .34), (1.80, .40)], .8), ([(-2.85, .14), (-2.30, .28), (-1.60, .30), (-1.10, .26)], .9), ([(-3.05, .50), (-2.80, .95), (-1.90, 1.22)], .7), ([(1.75, .55), (1.30, .52), (.92, .42)], .7)]
    pen('cd_headfold', [(pts, .0044 * k) for pts, k in HF], 'fold3', hp, one('head'), .0016, lambda q: np.tile([0, 1.655, 0.], (len(q), 1)))
    dye('soft', .07 if dark else .08, .10 if dark else .20, .50); dye('belt', .06); dye('softtabi', .10, .10 if dark else .42, .16); dye('softcuff', .05); STAIN['boot3'] = '17181c' if dark else '333b47'
    for p_ in parts:
        if p_['name'] == 'softtabi': v = p_['v'].astype(float); m = mirror(v); stain(p_, .098 + .30 * np.maximum(v[:, 2] - .04, 0) - v[:, 1], .004)
    pj = around(jacket, R=.17, z0=0., r0=.34); FL = [([(.185, 1.150), (.200, 1.200), (.215, 1.262)], .9), ([(.225, 1.135), (.236, 1.180), (.246, 1.235)], .8)]; ink('cd_fold', FL + mirror2(FL), .0034, 'dim' if dark else 'inkline', pj, weights, .0024)
    ins = lambda p: np.minimum.reduce([np.maximum(jacket(p) - .003, np.maximum(cut(p), 1.05 - p[..., 1])), np.maximum(tr(p) - .004, np.maximum(p[..., 1] - 1.06, .39 - p[..., 1])), np.maximum(footwear.shod(p) - .012, p[..., 1] - .40), np.maximum(arm(mirror(p)) - .0110, np.maximum(WRS(p) - .202, .2 - np.abs(p[..., 0]))), np.maximum(cowl(p) - .02, 1.44 - p[..., 1])])
    skin(ins, where=lambda c: c[:, 1] < 1.45); save(style)

if __name__ == '__main__':
    for st in (sys.argv[1:] or ['heron', 'thorn']): make(st)
