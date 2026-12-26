"""Armor 2, Temple Bell: plates bent out of a broken temple bell. Green bronze, raised bands, rows of round studs, straw rope with paper strips.
Fit: very wide and round, a walking bell. The heaviest of all."""
from bare import *
C_ = np.pi * .17; T = .05
start(dict(BARE, bronze='66503a', bronzed='4d3c2d', band='92703c', stud='a07c44', iron='34332f', straw5='ad9868', straw5d='9a7c45', paper='e9e1cb', pad='4a3f33', trou5='4b4238', clothx='6b5d49', wrap5='8a7a5c'), ['pad', 'trou5', 'clothx', 'paper', 'wrap5'])
STAIN['bronze'] = STAIN['bronzed'] = '6f8f7c'                                   # pale green where the weather ran down
# ---------- the body of the bell ----------
YB = [.98, 1.02, 1.08, 1.16, 1.25, 1.33, 1.40, 1.45, 1.48]
BW = PI(YB, [.226, .222, .216, .214, .216, .218, .206, .178, .146]); BD = PI(YB, [.196, .192, .186, .184, .187, .187, .170, .144, .120])
def bell(p): y = np.clip(p[..., 1], YB[0], YB[-1]); return np.maximum(tube(p, BW(y).astype(f32), BD(y).astype(f32), .002), p[..., 1] - 1.50)
HOLE = lambda p: cap(mirror(p), S + np.array([-.022, .040, 0]), S + np.array([.060, -.110, 0]), .078, .094)
NCK = lambda p: cap(p, (0, 1.70, .034), (0, 1.450, .010), .106, .100)
bcut = lambda p, a=0.: np.maximum.reduce([-HOLE(p) + a, -NCK(p) + a, 1.000 + a - p[..., 1]]).astype(f32)
def shell(p):
    y = p[..., 1]; a = np.arctan2(p[..., 0], p[..., 2]); seam = .0030 * np.exp(-(np.minimum(np.abs(np.abs(p[..., 0]) - .148), 9) / .004) ** 2); dent = .008 * np.exp(-((p[..., 0] + .09) ** 2 + (y - 1.18) ** 2) / .0011) * (p[..., 2] > 0)
    d = bell(p) + seam + dent; return np.maximum(np.maximum(d, -d - .0095), bcut(p)).astype(f32)
v, F = mc(shell, (-.26, .98, -.23), (.26, 1.50, .23), .0034, 17000); add('bell', v, F, 'bronze', belt_weights)
def bands(p):          # the raised bands of a temple bell: three lying, four standing
    y = p[..., 1]; a = np.arctan2(p[..., 0], p[..., 2]); d = np.abs(bell(p) - .0040) - .0055; lie = np.minimum.reduce([np.abs(y - 1.010) - .0115, np.abs(y - 1.150) - .0085, np.abs(y - 1.166) - .0028, np.abs(y - 1.345) - .0085]); st = np.minimum.reduce([np.abs(np.abs(p[..., 0]) - .020), 9 + 0 * y]) - .0045
    st = np.maximum(st, 1.02 - y); return np.maximum.reduce([d, np.minimum(lie, st), bcut(p, .002)]).astype(f32)
v, F = mc(bands, (-.26, .99, -.23), (.26, 1.50, .23), .0029, 17000); add('bellband', v, F, 'band', belt_weights)
rim = lambda p: np.maximum.reduce([np.abs(bell(p) - .001) - .0085, np.minimum(np.abs(HOLE(p) - .004) - .0058, np.abs(NCK(p) - .004) - .0062), -HOLE(p) - .003, -NCK(p) - .003, 1.0 - p[..., 1]]).astype(f32)
v, F = mc(rim, (-.26, .99, -.23), (.26, 1.51, .23), .0030, 9000); add('bellrim', v, F, 'iron', belt_weights)
def studs(name, pj, spots, r, h, mat, wf, centre=spine_c):
    """Round studs standing on a surface."""
    P0 = pj(np.array(spots, float), 0.); P1 = pj(np.array(spots, float), .01); N = (P1 - P0) / np.linalg.norm(P1 - P0, axis=1)[:, None]; V = []; F_ = []; n = 9; k = 0
    prof = [(1.0, -.25), (1.0, .25), (.78, .72), (.40, .97), (.0, 1.05)]
    for c, m_ in zip(P0, N):
        a_ = np.cross(m_, [0, 1, 0.] if abs(m_[1]) < .9 else [1., 0, 0]); a_ /= np.linalg.norm(a_); b_ = np.cross(m_, a_); base = k
        for q, z_ in prof[:-1]:
            for t in np.linspace(0, 2 * np.pi, n, endpoint=False): V.append(c + (a_ * np.cos(t) + b_ * np.sin(t)) * r * q + m_ * h * z_); k += 1
        V.append(c + m_ * h * prof[-1][1]); k += 1
        for i in range(3):
            for j in range(n): A = base + i * n + j; B = base + i * n + (j + 1) % n; F_ += [[A, B, A + n], [B, B + n, A + n]]
        for j in range(n): F_.append([base + 3 * n + j, base + 3 * n + (j + 1) % n, k - 1])
        W0 = np.array(V[base:k]); f = np.array(F_[-(3 * 2 * n + n):]); cc = c
        q0 = f[0] - base; nr = np.cross(W0[q0[1]] - W0[q0[0]], W0[q0[2]] - W0[q0[0]]); out = W0[q0].mean(0) - (c + m_ * h * .3)
        if nr @ out < 0: F_[-(3 * 2 * n + n):] = [x[::-1] for x in F_[-(3 * 2 * n + n):]]
    add(name, np.array(V), np.array(F_), mat, wf)
bpj = around(bell, R=.20, z0=.002, r0=.40)
sp = []
for yy in (1.205, 1.250, 1.295):
    for u_ in np.arange(-15, 16) * .0405 + .02025:
        q = bpj(np.array([[u_, yy]]), 0.)[0]
        if abs(q[0]) < .034 or abs(abs(q[0]) - .148) < .012 or HOLE(q[None].astype(f32))[0] < .016: continue
        sp.append((u_, yy))
for u_ in np.arange(-15, 16) * .0405 + .02025:
    q = bpj(np.array([[u_, 1.090]]), 0.)[0]
    if abs(q[0]) > .034 and abs(abs(q[0]) - .148) > .012: sp.append((u_, 1.090))
studs('studs', bpj, sp, .0125, .0130, 'stud', belt_weights)
# high collar, open at the front
CA = lambda p, r: cap(p, (0, 1.70, .026), (0, 1.450, .004), r + .012, r)
def collar(p, kind='plate'):
    y = p[..., 1]; a = np.arctan2(p[..., 0], p[..., 2] - .012); top = 1.560 - .062 * ss(1.55, .35, np.abs(a)); d = CA(p, .1010)
    if kind == 'rim': return np.maximum(np.abs(d) - .0082, np.abs(y - top) - .0056).astype(f32)
    return np.maximum.reduce([np.abs(d) - .0052, y - top, 1.425 - y]).astype(f32)
v, F = mc(collar, (-.15, 1.41, -.14), (.15, 1.58, .16), .0030, 8000); add('collar5', v, F, 'bronzed', belt_weights)
v, F = mc(lambda p: collar(p, 'rim'), (-.15, 1.46, -.14), (.15, 1.58, .16), .0027, 4500); add('collarrim5', v, F, 'iron', belt_weights)
# ---------- shoulders: two great caps, one inside the other ----------
G0 = np.array([.190, 1.452, -.004]); GD = np.array([.66, -.75, 0]); GD /= np.linalg.norm(GD); GO = np.array([-GD[1], GD[0], 0])
def cap5(p, side, kind='plate'):
    q = p * np.array([side, 1, 1], f32) - G0.astype(f32); t = q @ GD.astype(f32); o = q @ GO.astype(f32); z = q[..., 2]; res = np.full(t.shape, 9., f32)
    for i, (c, r1, lift, hl) in enumerate(((.040, .126, -.052, .092), (.112, .118, -.036, .048), (.160, .114, -.026, .040))):
        d = np.sqrt((np.maximum(np.abs(t - c) - hl * .35, 0) * (.95 if i == 0 else .55)) ** 2 + (z * .92) ** 2 + (o - lift) ** 2) - r1; e = np.maximum.reduce([np.abs(t - c) - hl, -(o - lift) + .030])
        if kind == 'plate': x = np.maximum(np.maximum(d, -d - .0085), e)
        else: x = np.maximum.reduce([np.abs(d - .0010) - .0070, np.minimum(np.abs(t - c - hl) - .0060, np.abs(o - lift - .030) - .0058), e - .004])
        res = np.minimum(res, x)
    return res.astype(f32)
sw5 = lambda n: (lambda v: (lambda k: {n: k, 'chest': 1 - k})(ss(.120, .160, np.abs(v[:, 0]))))
for s, n in ((1, 'sode'), (-1, 'sodeR')):
    a0, a1 = np.array([.07, 1.20, -.17]), np.array([.42, 1.62, .16]); lo, hi = (a0, a1) if s > 0 else (np.array([-a1[0], a0[1], a0[2]]), np.array([-a0[0], a1[1], a1[2]]))
    v, F = mc(lambda p: cap5(p, s), lo, hi, .0036, 11000); add('cap5', v, F, 'bronze', sw5(n)); v, F = mc(lambda p: cap5(p, s, 'rim'), lo, hi, .0031, 7000); add('caprim5', v, F, 'iron', sw5(n))
    def cpj(uv, off, s=s):      # (across the arm as an angle, down the shoulder) on the first cap
        th = uv[:, 0]; w = np.outer(np.cos(th), GO) + np.outer(np.sin(th), Z); st = G0 + np.outer(uv[:, 1], GD) + GO * -.052 + w * .22; q = onto(st, -w, off, lambda p: np.sqrt((np.maximum(np.abs((p - G0.astype(f32)) @ GD.astype(f32) - .040) - .0322, 0) * .95) ** 2 + (p[..., 2] - G0[2]) ** 2 * .92 ** 2 + ((p - G0.astype(f32)) @ GO.astype(f32) + .052) ** 2) - .126); return q * [s, 1, 1]
    studs('capstuds', cpj, [(th, .062) for th in np.linspace(-.95, .95, 6)] + [(th, .022) for th in np.linspace(-.80, .80, 5)], .0120, .0125, 'stud', sw5(n))
# ---------- skirt: six broad plates, three rows each ----------
SK = {'F': (.47, .44, .43), 'S': (1.18, .52, .40), 'B': (2.52, .56, .43)}; SA = 1.22; W0, W1 = .172, .190
def panel(p, name, kind='plate'):
    side = 1 if name.endswith('L') else -1; a0, hw, ln = SK[name[2]]; x = p[..., 0] * side; y, z = p[..., 1], p[..., 2]; t = 1.046 - y; n = 3; pitch = ln / n; a = np.arctan2(x / SA, z); da = (a - a0 + np.pi) % (2 * np.pi) - np.pi; r = np.hypot(x / SA, z); g = np.sqrt((np.sin(a) * SA) ** 2 + np.cos(a) ** 2); res = np.full(t.shape, 9., f32)
    for i in range(n):
        c = pitch * (i + .5); w = W0 + W1 * t + .006 * i; cy = (r - w) * .92 * g ** .5; arc = np.abs(da) * w * g; wide = (hw - .02) * w * g
        if kind == 'plate': d = np.maximum.reduce([np.abs(cy) - .0060, np.abs(t - c) - pitch * .56, arc - wide])
        else: d = np.minimum(np.maximum.reduce([np.abs(cy - .001) - .0085, np.abs(t - c - pitch * .50) - .0065, arc - wide - .001]), np.maximum.reduce([np.abs(cy) - .0075, np.abs(arc - wide) - .0036, np.abs(t - c) - pitch * .56]))
        res = np.minimum(res, d)
    return res.astype(f32)
for name in ('skFL', 'skSL', 'skBL', 'skFR', 'skSR', 'skBR'):
    s = 1 if name.endswith('L') else -1; lo, hi = np.array([-.03, .58, -.30]), np.array([.34, 1.06, .30])
    if s < 0: lo[0], hi[0] = -hi[0], -lo[0]
    if name[2] == 'F': lo[2] = -.02
    if name[2] == 'B': hi[2] = .02
    v, F = mc(lambda p: panel(p, name), lo, hi, .0040, 6000); add('skirt5', v, F, 'bronze' if name[2] != 'S' else 'bronzed', one(name)); v, F = mc(lambda p: panel(p, name, 'rim'), lo, hi, .0034, 5000); add('skirtrim5', v, F, 'iron', one(name))
    a0, hw, ln = SK[name[2]]
    def ppj(uv, off, s=s): t = uv[:, 1]; w = W0 + W1 * t + .006 * np.floor(t / (ln / 3)) + off + .0060; return np.stack([np.sin(uv[:, 0]) * SA * w * s, 1.046 - t, np.cos(uv[:, 0]) * w], 1)
    studs('skirtstuds', ppj, [(a0 + k * (hw - .10) / 1.5, ln / 3 * (i + .42)) for i in range(3) for k in (-1.5, -.5, .5, 1.5)], .0118, .0120, 'stud', one(name))
# ---------- straw rope with paper strips: nobody may ring this bell ----------
RY = lambda p: 1.052 + .018 * np.cos(np.arctan2(p[..., 0], p[..., 2]) + .5)
def rope(p): a = np.arctan2(p[..., 0], p[..., 2]); q = bell(p) - .0230; y = p[..., 1] - RY(p); r = .0205 + .004 * np.cos(a - 2.2); ph = np.arctan2(y, q); return (np.hypot(q, y) - r + .0052 * np.abs(np.sin((ph * 1.0 + a * 15.) * 1.5))).astype(f32)
v, F = mc(rope, (-.29, .99, -.27), (.29, 1.12, .27), .0031, 26000); add('rope5', v, F, 'straw5', belt_weights)
rng5 = np.random.default_rng(3)
def onrope(a, dy, out=.040): q = bpj(np.array([[a * .20, 1.052 + .018 * np.cos(a + .5) + dy]]), out)[0]; return q
for a in (.62, -.62, 2.35, -2.35, np.pi, 1.52, -1.52):
    if abs(a - 1.52) < .01: continue                      # there hangs his scabbard
    b = onrope(a, -.012); o = np.array([np.sin(a), 0, np.cos(a)]); sd = np.array([np.cos(a), 0, -np.sin(a)]); w = 'hips'; x = 0; P_ = []
    for i in range(3):           # one strip of paper, folded to and fro: every part hangs from the whole width of the one above
        c0 = b + sd * (.0045 * (-1) ** i + .002 * i) + np.array([0, -.031 * i, 0]) + o * (.006 + .0045 * i); ribbon('shide', [c0, c0 + sd * .003 * (-1) ** i + np.array([0, -.020, 0]) + o * .004, c0 + sd * .006 * (-1) ** i + np.array([0, -.040, 0]) + o * .002], .034 - .003 * i, .0026, 'paper', one('hips'), lambda q, o=o: o + np.array([0, .25 * (-1) ** i, 0]), 5)
    for k in range(5): g = rng5.uniform(-.012, .012); c0 = onrope(a + .16, -.010); L = rng5.uniform(.05, .085); many('straws', [lock([c0 + sd * g, c0 + sd * g * 1.6 + np.array([0, -L * .5, 0]) + o * .004, c0 + sd * g * 2.2 + np.array([0, -L, 0]) + o * .003], .0032, .8, 5, 5)], 'straw5d', one('hips'))
# ---------- padding under the bronze, thick sleeves, wide trousers, iron on forearms and shins ----------
WRS = lambda p: (mirror(p) - E.astype(f32)) @ U.astype(f32)
sl = lambda p: smin(trunk(mirror(p)) - .010, arm(mirror(p)) - .0200 - .006 * np.abs(np.sin((mirror(p) - S.astype(f32)) @ D.astype(f32) * np.pi / .036)), .03)
cloth('softpad', sl, lambda p: np.maximum.reduce([WRS(p) - .045 - 9 * (np.abs(p[..., 0]) < .2), 1.04 - p[..., 1] - 9 * (np.abs(p[..., 0]) > .2), -cap(p, (0, 1.66, .016), (0, 1.462, -.004), .074, .072)]), .007, (-.43, 1.02, -.18), (.43, 1.54, .18), .0036, 16000, 'pad')
tr = baggy('trou5', [(.36, .012), (.42, .032), (.50, .050), (.62, .050), (.78, .034), (.92, .014), (1.05, .004)])
def kote(p, kind='plate'):
    m = mirror(p); q = m - E.astype(f32); t = q @ U.astype(f32); a = np.arctan2(q @ FO.astype(f32), q[..., 2]) - 1.05; d = arm(m) - .0170 - .010 * ss(.05, .20, t)
    if kind == 'rim': return np.maximum(np.abs(d - .001) - .0070, np.minimum.reduce([np.abs(t - .008), np.abs(t - .100), np.abs(t - .204)]) - .0055).astype(f32)
    return np.maximum.reduce([np.abs(d) - .0048, .008 - t, t - .204]).astype(f32)
v, F = mc(lambda p: np.maximum(kote(p), .2 - np.abs(p[..., 0])), (-.44, .90, -.10), (.44, 1.22, .10), .0030, 8000); add('kote5', v, F, 'bronzed', weights)
v, F = mc(lambda p: np.maximum(kote(p, 'rim'), .2 - np.abs(p[..., 0])), (-.44, .90, -.10), (.44, 1.22, .10), .0027, 6500); add('koterim5', v, F, 'iron', weights)
sh = shinwraps('wrap5')
import footwear; footwear.bell_boots('bronze', 'iron', 'stud', 'pad')
def greave(p, kind='plate'):
    m = mirror(p); y = p[..., 1]; a = np.arctan2(m[..., 0] - .150 - .05 * (.35 - y), m[..., 2] + .004) - .15; d = leg(m) - .0235; top = .470
    knee = np.maximum(np.abs(ell(m, K + np.array([.002, .006, .004]), (.074, .070, .080))) - .0060, -(m[..., 2] - .026))
    if kind == 'rim': return np.minimum(np.maximum(np.abs(d) - .0080, np.minimum.reduce([np.abs(y - .438), np.abs(y - .118)]) - .0060), np.maximum(np.abs(ell(m, K + np.array([.002, .006, .004]), (.074, .070, .080))) - .0085, np.abs(m[..., 2] - .030) - .0050)).astype(f32)
    return np.minimum(np.maximum.reduce([np.abs(d - .003 * np.cos(np.clip(a, -.5, .5) * 3)) - .0052, y - .438, .118 - y, np.abs(a) - 2.1]), knee).astype(f32)
v, F = mc(greave, (-.28, .09, -.15), (.28, .62, .17), .0032, 13000); add('greave5', v, F, 'bronze', weights)
v, F = mc(lambda p: greave(p, 'rim'), (-.28, .09, -.15), (.28, .62, .17), .0029, 8000); add('greaverim5', v, F, 'iron', weights)
# ---------- the hat is a bell of its own: high, round, with a loop to hang it by ----------
PR = [0, .034, .066, .094, .113, .1235, .1300, .1365, .1450, .1530]; PY = [1.858, 1.854, 1.843, 1.822, 1.792, 1.758, 1.728, 1.704, 1.684, 1.672]; HX, HZ, HC = 1., 1.10, -.004
def hr(y): return np.interp(y, PY[::-1], PR[::-1])
def hat(p, kind='plate'):
    x, y, z = p[..., 0], p[..., 1], (p[..., 2] - HC) / HZ; r = np.hypot(x, z); a = np.arctan2(x, z); top_ = np.interp(r, PR, PY); d = np.where(y > 1.80, (y - top_) * np.interp(r, [0, .06, .10, .13], [1., .93, .70, .35]), (r - hr(y)) * .96)
    if kind == 'rim': return np.maximum(np.abs(d - .002) - .0090, np.abs(y - 1.676) - .0085).astype(f32)
    if kind == 'band':
        up_ = np.abs((((a / (2 * np.pi)) * 4 + .5) % 1.) - .5) * 2 * np.pi / 4 * r; return np.maximum(np.abs(d - .0030) - .0050, np.minimum.reduce([np.abs(y - 1.716) - .0052, np.abs(y - 1.726) - .0022, np.abs(y - 1.806) - .0050, np.maximum(up_ - .0060, 1.716 - y)])).astype(f32)
    if kind == 'loop': c_ = np.hypot(x, y - 1.868); return np.minimum(np.sqrt((c_ - .021) ** 2 + (z * HZ) ** 2) - .0080 + .0016 * np.sin(np.arctan2(x, y - 1.868) * 9), np.maximum(np.hypot(x, z) - .030, np.abs(y - 1.856) - .0070)).astype(f32)
    return np.maximum(np.maximum(d, -d - .0085), 1.671 - y).astype(f32)
hd = one('head')
v, F = mc(hat, (-.18, 1.65, -.20), (.18, 1.88, .19), .0030, 11000); add('hat@helmet', v, F, 'bronze', hd)
v, F = mc(lambda p: hat(p, 'band'), (-.17, 1.69, -.19), (.17, 1.88, .18), .0027, 9000); add('hatband@helmet', v, F, 'band', hd)
v, F = mc(lambda p: hat(p, 'rim'), (-.18, 1.65, -.20), (.18, 1.70, .19), .0028, 5000); add('hatrim@helmet', v, F, 'iron', hd)
v, F = mc(lambda p: hat(p, 'loop'), (-.05, 1.835, -.05), (.05, 1.905, .04), .0024, 3000); add('hatloop@helmet', v, F, 'band', hd)
def hpj(uv, off): a, y = uv[:, 0], uv[:, 1]; r = hr(y) + .001 + off; return np.stack([np.sin(a) * r, y + .25 * off, np.cos(a) * r * HZ + HC], 1)
studs('hatstuds@helmet', hpj, [(a + k * np.pi / 16, y_) for k, y_ in enumerate((1.788, 1.764, 1.742)) for a in np.linspace(0, 2 * np.pi, 16, endpoint=False) if min(abs((a + k * np.pi / 16) % (np.pi / 2)), np.pi / 2 - (a + k * np.pi / 16) % (np.pi / 2)) > .10], .0095, .0105, 'stud', hd)
many('hatcord@helmet', [lock([(s * .098, 1.690, .020), (s * .082, 1.600, .056), (s * .045, 1.545, .098), (s * .004, 1.522, .110)], .0050, .9, 16, 7) for s in (1, -1)], 'straw5d', hd)
liner = lambda p: np.maximum.reduce([np.abs(ell(p, (0, 1.672, -.004), (.0980, .108, .120))) - .0040, 1.672 - p[..., 1]]).astype(f32); v, F = mc(liner, (-.13, 1.65, -.15), (.13, 1.80, .14), .0032, 3000); add('softliner@helmet', v, F, 'clothx', hd)

ins = lambda p: np.minimum.reduce([np.maximum(sl(p), np.maximum(WRS(p) - .045 - 9 * (np.abs(p[..., 0]) < .2), -cap(p, (0, 1.66, .016), (0, 1.462, -.004), .074, .072))), np.maximum(tr(p) - .006, np.maximum(p[..., 1] - 1.05, .37 - p[..., 1])), np.maximum(leg(mirror(p)) - .02, np.maximum(p[..., 1] - .43, .02 - p[..., 1])), np.maximum(arm(mirror(p)) - .012, np.maximum(WRS(p) - .200, .2 - np.abs(p[..., 0])))])
dye('soft', .10, .16, .55)
def runs(u, below, long_, seed):      # water runs down from every band and stud and leaves green: > 0 = green. below = metres under the place it came from
    f = lambda k, q: .5 + .5 * np.sin(u * k + q + 1.7 * np.sin(u * k * .37 + q)); L = long_ * (f(118., seed) ** 6 * .95 + f(203., seed * 2 + 1) ** 8 * .8 + f(47., seed * 3 + 2) ** 9 * .8); return np.where(below > -.002, L - below - .010, -.02)
for p_ in parts:
    if p_['mat'] not in ('bronze', 'bronzed'): continue
    v = p_['v'].astype(float); x, y, z = v.T; u = np.arctan2(x, z) * .19; w_ = np.full(len(v), -.02); n_ = p_['name']; top_of = lambda ys, L, sd: [np.maximum(w_, runs(u + .31 * k, yb - y, L, sd + k)) for k, yb in enumerate(ys)]
    if n_ == 'bell': w_ = np.max(top_of([1.336, 1.298, 1.156, 1.078], .085, 1.), 0)
    elif n_.startswith('hat'): w_ = np.max(top_of([1.800, 1.712], .070, 2.), 0)
    elif n_ == 'collar5': w_ = runs(u, 1.52 - y, .05, 3.)
    elif n_ == 'skirt5': u = u * 1.25; w_ = np.max(top_of([1.046, .895, .750], .115, 4.), 0)
    elif n_ == 'cap5': q = v * [1, 1, 1]; q[:, 0] = np.abs(q[:, 0]); t = (q - G0) @ GD; w_ = np.max([runs(z * 1.1 + .13 * k + x * .3, t - t0, .060, 6. + k) for k, t0 in enumerate((-.03, .078, .128))], 0)
    elif n_ == 'greave5': u = np.arctan2(np.abs(x) - .15, z) * .06 * 2.2 + (x > 0) * .4; w_ = np.max(top_of([.560, .430], .16, 9.), 0)
    elif n_ == 'bootplate': w_ = runs(x * 1.4 + z * .9, .105 - y, .055, 13.)
    elif n_ == 'boottoe': w_ = .010 - .10 * np.abs(y - .030) - .012 * (1 + noise(v, 60., 3))
    elif n_ == 'kote5': u = np.arctan2(z, np.abs(x) - .33) * .05 * 2.2; w_ = runs(u, 1.19 - y, .09, 11.)
    stain(p_, w_, .006); p_['uv'] = (np.stack([np.arctan2(x, z) * .17 + .35 * x, y], 1) + 2.).astype(f32); p_['c'] = (np.ones((len(v), 3)) * (1 - .14 * ss(.2, .7, noise(v, 26., 8)))[:, None]).astype(f32)
skin(ins, where=lambda c: c[:, 1] > .9)
save('temple_bell')
