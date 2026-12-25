"""Armor 1, Night Tide: a dock worker's quilted jacket and gathered trousers, and a wave in dark blue ink that breaks over his right shoulder.
Fit: short, plain and stiff. The slimmest of all, but cloth, not a second skin."""
from bare import *
start(dict(BARE, quilt='a29d8d', edge='26345c', ink='1a254e', trouser='4d463e', sash='35446e', thread='ece6d3', thread2='5b6c98', wrapn='33426a', cordn='b9b09a', seam='4b4a48', dyeedge='26345c'), ['quilt', 'edge', 'trouser', 'sash', 'wrapn'])
T = .05; C_ = np.pi * .17
base = loose([(.80, .204), (.88, .196), (.97, .182), (1.07, .168), (1.22, .176), (1.34, .188), (1.41, .186), (1.450, .163), (1.482, .122), (1.51, .088), (1.53, .078)],
             [(.80, .166), (.88, .160), (.97, .146), (1.07, .130), (1.22, .131), (1.34, .131), (1.41, .121), (1.450, .108), (1.482, .094), (1.51, .080), (1.53, .076)], .067, .062, .070, .19)
TA = lambda p: (mirror(p) - E.astype(f32)) @ U.astype(f32); TU = lambda p: (mirror(p) - S.astype(f32)) @ D.astype(f32)
def solid(p):          # a few honest folds: at the elbow and under the arm
    a = np.arctan2(p[..., 2], np.abs(p[..., 0]) - .26); t = TA(p); f = .0042 * np.abs(np.sin(t * 58 + 1.5 * np.sin(a * 1.4))) ** 3 * ss(-.085, -.03, t) * ss(.07, .02, t) * (np.abs(p[..., 0]) > .20); return base(p) + f
neck = lambda p: cap(p, (0, 1.66, .016), (0, 1.462, -.006), .070, .068)
HEM = lambda p: .872 + .016 * ss(.0, .10, p[..., 2])
CUFF = .128
slit = lambda p: np.maximum(np.abs(p[..., 2] + .005) - .003 - .16 * np.maximum(.975 - p[..., 1], 0), p[..., 1] - .975) + 9. * (np.abs(p[..., 0]) < .10)
def cut(p):
    x, y = p[..., 0], p[..., 1]; arm_ = np.where(np.abs(x) > .214, 1., 0.); a = np.maximum(-neck(p), TA(p) - CUFF - 9 * (1 - arm_))
    return np.maximum(np.maximum(a, (HEM(p) - y) * (1 - arm_) - 9 * arm_), -slit(p) * (1 - arm_) - 9 * arm_)
W = hem_weights()
def fold_line(y): return np.interp(y, [.84, .98, 1.10, 1.25, 1.36, 1.44, 1.50], [-.104, -.102, -.095, -.062, -.012, .034, .056])     # left side lies over the right
gap = lambda p: np.maximum(np.maximum(1.352 - p[..., 1], np.abs(p[..., 0] - .006) - (p[..., 1] - 1.352) * .42), .02 - p[..., 2])
cloth('softjacket', lambda p: smax(solid(p), -gap(p), .004), cut, .0110, (-.44, .82, -.20), (.44, 1.54, .20), .0034, 30000, 'quilt', W)
def band(p):           # one dark band from the neck across the chest to the hem
    y = p[..., 1]; x = p[..., 0]; d = solid(p); L = np.maximum(np.abs(x - fold_line(y)) - .0175, .015 - p[..., 2]); R = np.maximum.reduce([np.abs(x + np.interp(y, [1.34, 1.44, 1.50], [-.018, .038, .060])) - .0160, .015 - p[..., 2], 1.352 - y])
    n = neck(p); ring = np.maximum.reduce([n - .0160, -n - .0015, 1.445 - y, p[..., 2] - .06]); f = np.maximum(np.maximum(d - .0055, -d - .004), np.minimum(L, R)); f = np.maximum(f, y - 1.488); r = np.maximum(ring, y - 1.512 + .30 * np.maximum(p[..., 2] + .02, 0))
    return np.maximum(smin(f, r.astype(f32), .010), HEM(p) - .002 - y).astype(f32)
v, F = mc(band, (-.18, .85, -.12), (.18, 1.54, .20), .0028, 12000); add('softband', v, F, 'edge', W)
cloth('softhem', lambda p: solid(p) - .0024, lambda p: np.maximum(cut(p), p[..., 1] - HEM(p) - .020 + 9 * (np.abs(p[..., 0]) > .222)), .0145, (-.25, .82, -.21), (.25, .93, .21), .0030, 8000, 'edge', W)
cloth('softcuff', lambda p: solid(p) - .0024, lambda p: np.maximum(np.abs(TA(p) - CUFF + .013) - .0165, .2 - np.abs(p[..., 0])), .0145, (-.44, .95, -.11), (.44, 1.16, .11), .0028, 7000, 'edge', W)
SY = lambda p: p[..., 1] - 1.066 - .026 * p[..., 0]       # narrow sash, tied flat on the right; the cloth bulges a little over and under it
def sash(p): t = SY(p); return np.maximum(np.abs(solid(p) - .0045 + .0018 * np.abs(np.sin(t * np.pi / .0145))) - .0062, np.abs(t) - .0290).astype(f32)
v, F = mc(sash, (-.21, 1.02, -.18), (.21, 1.12, .18), .0028, 8000); add('softsash', v, F, 'sash', belt_weights)
pj = around(base.body, R=.17, z0=0., r0=.40)
b = pj(np.array([[-.118, 1.063]]), .012)[0]
for i, (dx, dy, w_) in enumerate(((-.050, -.030, .024), (.036, -.044, .024), (-.006, -.085, .022))): ribbon('softtie', [b, b + np.array([dx * .5, dy * .3, .012]), b + np.array([dx, dy, .010])], w_, .0045, 'sash', one('hips'), outward, 9, (.55, 1.))
v, F = mc(lambda p: rbox(p, b + [0, 0, .004], (.015, .017, .010), .007), b - .04, b + .04, .0026, 700); add('softknot', v, F, 'sash', one('hips'))
# work trousers, gathered under the knee, and shins wrapped in strips you can count
tr = baggy('trouser', [(.375, .012), (.415, .026), (.47, .040), (.55, .040), (.70, .030), (.86, .014), (1.05, .006)], .375, .0040, 19000)
def shin(p):
    m = mirror(p); y = p[..., 1]; a = np.arctan2(m[..., 0] - .150, m[..., 2] + .004); sp = ((y / .034 - a / (2 * np.pi) + .16 * np.sin(a * 2 + .6) + .5) % 1.); return leg(m) - .0080 - .0068 * sp - .004 * ss(.35, .42, y)
cloth('softwraps', shin, lambda p: np.maximum(p[..., 1] - .428, .084 - p[..., 1]), .008, (-.27, .06, -.14), (.27, .45, .13), .0030, 15000, 'wrapn')
def cords(p): return np.maximum(np.abs(shin(p) - .004) - .0036, np.abs(p[..., 1] - .398 - .006 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 3)) - .0065).astype(f32)
v, F = mc(cords, (-.27, .37, -.14), (.27, .43, .13), .0028, 3000); add('softcord', v, F, 'cordn', weights)
# short wraps round his hands' wrists, in the same blue
def wrist(p):
    m = mirror(p); t = TA(p); q = m - E.astype(f32); a = np.arctan2(q @ FO.astype(f32), q[..., 2]); return np.maximum(arm(m) - .0045 - .0045 * ((t / .021 + a / (2 * np.pi)) % 1.), np.abs(t - .180) - .034).astype(f32)
v, F = mc(lambda p: np.maximum(wrist(p), .2 - np.abs(p[..., 0])), (-.42, .90, -.08), (.42, 1.08, .08), .0026, 6000); add('sleevewrist', v, F, 'wrapn', weights)
streak = lambda v: .565 + .030 * np.sin(np.arctan2(np.abs(v[:, 0]) - .125, v[:, 2]) * 3 + 1) + .050 * noise(v * np.array([1, .16, 1]), 150., 3) + .022 * noise(v * np.array([1, .3, 1]), 420., 5)       # he stood in the vat: the dye ends in a ragged edge
rel = lambda h, g: (np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]) / np.array([int(g[i:i + 2], 16) / 255 for i in (0, 2, 4)])) ** 2.2
dye('soft', .07, .10, .45); dye('softjacket', .05, .0)
STAIN['trouser'] = '2a3a63'
for q_ in [q for q in parts if q['name'] == 'softtrousers']: stain(q_, streak(q_['v'].astype(float)) - q_['v'][:, 1], .030)

# ---- the wave: from the hem at his left hip across the spine, breaking over the right shoulder ----
big = curve([(C_ - .300, .86), (C_ - .262, .980), (C_ - .205, 1.090), (C_ - .125, 1.190), (C_ - .030, 1.270), (C_ + .060, 1.318), (C_ + .125, 1.318), (C_ + .165, 1.280), (C_ + .172, 1.232)], 70)
under = curve([(C_ + .172, 1.232), (C_ + .140, 1.258), (C_ + .092, 1.252), (C_ + .062, 1.205), (C_ + .062, 1.135), (C_ + .092, 1.062), (C_ + .150, 1.010), (C_ + .212, 1.005), (C_ + .255, 1.040), (C_ + .295, 1.055), (C_ + .322, 1.030)], 80)
rest_ = curve([(C_ + .322, 1.030), (C_ + .298, 1.034), (C_ + .286, 1.005), (C_ + .305, .965), (C_ + .360, .940), (C_ + .430, .925), (C_ + .490, .86)], 40)
sea = Polygon(np.vstack([big, under[1:], rest_[1:]])).buffer(0); flow = lambda pts, w_: tongue(pts, w_, .0014)
front = Polygon(curve([(C_ - .46, .86), (C_ - .42, .925), (C_ - .36, .965), (C_ - .30, .960), (C_ - .25, .93), (C_ - .22, .86)], 30)).buffer(0)
over = [tongue([(C_ + .030, 1.285), (C_ + .110, 1.345), (C_ + .190, 1.385), (C_ + .275, 1.392)], .060, .020, .6), tongue([(C_ + .095, 1.300), (C_ + .165, 1.330), (C_ + .225, 1.335), (C_ + .275, 1.318)], .040, .010, .7)]       # part of the crest flies on over the shoulder
bites = [flow(p_, w_) for p_, w_ in (          # where the brush ran dry, along the water
    ([(C_ - .235, .92), (C_ - .190, 1.050), (C_ - .110, 1.155), (C_ - .015, 1.232), (C_ + .060, 1.280), (C_ + .115, 1.282)], .0090), ([(C_ - .180, .91), (C_ - .135, 1.030), (C_ - .065, 1.125), (C_ + .010, 1.195), (C_ + .055, 1.235)], .0125),
    ([(C_ - .118, .905), (C_ - .080, 1.000), (C_ - .025, 1.080), (C_ + .025, 1.145)], .0095), ([(C_ - .055, .900), (C_ - .020, .970), (C_ + .030, 1.040)], .0085), ([(C_ + .020, .895), (C_ + .060, .945), (C_ + .110, .985)], .0070),
    ([(C_ + .110, .895), (C_ + .170, .945), (C_ + .235, .990), (C_ + .275, 1.022)], .0080), ([(C_ + .200, .895), (C_ + .250, .930), (C_ + .290, .955)], .0060), ([(C_ + .300, .895), (C_ + .345, .918)], .0050), ([(C_ - .39, .90), (C_ - .33, .935)], .0055),
    ([(C_ + .085, 1.322), (C_ + .160, 1.360), (C_ + .240, 1.376)], .0080))]
claws = [tongue([(a, b_), (a + dx * .55, b_ + dy * .35), (a + dx, b_ + dy)], w_) for a, b_, dx, dy, w_ in      # foam reaches forward like fingers
         ((C_ + .152, 1.300, .040, .004, .017), (C_ + .168, 1.265, .040, -.020, .016), (C_ + .160, 1.240, .014, -.046, .014), (C_ + .125, 1.256, .004, -.044, .013), (C_ + .095, 1.250, -.006, -.034, .010),
          (C_ - .060, 1.248, -.024, .034, .014), (C_ - .150, 1.165, -.028, .030, .013), (C_ + .015, 1.300, -.016, .036, .013), (C_ + .262, 1.045, .012, .030, .011), (C_ + .300, 1.050, .032, .012, .011), (C_ + .318, 1.032, .022, -.020, .010))]
drops = [blob(C_ + a, b_, r, r * 1.1, 40 + i) for i, (a, b_, r) in enumerate(((.206, 1.216, .0058), (.186, 1.176, .0044), (.220, 1.252, .0050), (.150, 1.190, .0032), (-.100, 1.262, .0046), (-.070, 1.300, .0032), (-.185, 1.185, .0040), (.345, 1.076, .0040), (.356, 1.044, .0030), (.215, 1.292, .0036)))]
wave = unary_union([unary_union([sea] + over).difference(unary_union(bites)), front] + claws + drops).intersection(Polygon([(-.3, .884), (1.2, .884), (1.2, 1.5), (-.3, 1.5)]))
shape('cd_wave', wave, 'ink', pj, W, .0040, .010)
spray = [tongue([(-.022, 3.0 * T), (.034, 2.35 * T), (.085, 1.75 * T), (.118, 1.05 * T)], .048, .001, .85), tongue([(-.004, 3.45 * T), (.070, 2.65 * T), (.140, 2.10 * T), (.180, 1.55 * T)], .044, .001, .85), tongue([(.070, 3.30 * T), (.120, 3.0 * T), (.170, 2.65 * T), (.205, 2.30 * T)], .026, .001, .9),
         blob(.160, .95 * T, .0055, .005, 3), blob(.202, 1.62 * T, .0050, .005, 4), blob(.190, 2.40 * T, .0040, .004, 5), blob(.120, .85 * T, .0035, .0035, 6)]
gaps_ = [flow([(.022, 2.62 * T), (.062, 2.15 * T), (.098, 1.55 * T)], .0060), flow([(.050, 2.95 * T), (.100, 2.52 * T), (.150, 2.02 * T)], .0060)]
shape('cd_spray', unary_union(spray).difference(unary_union(gaps_)), 'ink', on_limb(-1, S, E, solid), W, .0040, .010, limb_axis(-1, S, E))     # the crest goes on over his right sleeve

# ---- the drawing: seams, white running stitches, folds ----
for s in (1, -1):       # the sleeve is sewn on straight
    ink('cd_seam', [([(.000 + .006 * np.sin(a), a * T) for a in np.linspace(a0, a0 + 1.25, 5)], 1.) for a0 in (-.35, .85, 2.05)], .0050, 'seam', on_limb(s, S, E, solid), W, .0046, limb_axis(s, S, E))
segs = []; dark = []; box_ = wave.buffer(.004)
for uu in np.arange(-.51, .52, .037):
    for yy in np.arange(.900, 1.42, .0160):
        x_ = pj(np.array([[uu, yy]]), 0.)[0]
        if abs(yy - 1.066) < .036 or abs(x_[0]) > .150 or (yy > 1.36 and abs(x_[0]) > .125): continue
        if x_[2] > 0 and (abs(x_[0] - fold_line(yy)) < .026 or yy > 1.36 or (yy > 1.32 and abs(x_[0]) < .035)): continue
        P1, P2 = Point(uu % (2 * C_), yy + .004), Point(uu, yy + .004); (dark if (wave.buffer(-.004).contains(P1) or wave.buffer(-.004).contains(P2)) else segs).append(((uu, yy), (uu, yy + .0085))) if (wave.buffer(-.004).contains(P1) or wave.buffer(-.004).contains(P2) or not (box_.contains(P1) or box_.contains(P2))) else None
dashes('cd_stitch', segs, 'thread', pj, W, .0020, .0034); dashes('cd_stitch', dark, 'thread2', pj, W, .0018, .0050)
sp_ = unary_union(spray).buffer(.004)
for s in (1, -1):
    g = [((t, a), (t + .0085, a)) for a in np.arange(-.55 * T, 3.0 * T, .0300) for t in np.arange(.048, .215, .0160) if s > 0 or not sp_.contains(Point(t + .004, a))]; dashes('cd_stitch', g, 'thread', on_limb(s, S, E, solid), W, .0020, .0032, limb_axis(s, S, E))
FL = [([(.165, 1.020), (.140, .985), (.105, .965)], 1.), ([(.228, 1.320), (.180, 1.285), (.140, 1.290)], 1.), ([(.225, 1.255), (.190, 1.215), (.160, 1.170)], .8)]
ink('cd_fold', FL + mirror2(FL), .0044, 'seam', pj, W, .0036)
for s in (1, -1):
    ink('cd_fold', [([(.225, 2.1 * T), (.243, 1.1 * T), (.232, .1 * T)], 1.), ([(.262, 2.4 * T), (.272, 1.4 * T), (.262, .4 * T)], .9), ([(.060, -.1 * T), (.085, .4 * T), (.095, 1.0 * T)], .8)], .0044, 'seam', on_limb(s, S, E, solid), W, .0030, limb_axis(s, S, E))
    ink('cd_fold', [([(.120, 1.5 * T), (.230, 1.2 * T), (.350, 1.3 * T)], 1.), ([(.160, -.2 * T), (.260, .0), (.370, -.3 * T)], 1.), ([(.200, 3.0 * T), (.300, 2.9 * T), (.400, 3.1 * T)], 1.), ([(.330, .6 * T), (.400, .5 * T), (.470, .8 * T)], .9)], .0044, 'inkline', on_limb(s, HIP, K, tr), weights, .0030, limb_axis(s, HIP, K))
inside = lambda p: np.minimum.reduce([np.maximum(solid(p), np.maximum(cut(p), -gap(p))), np.maximum(tr(p) - .006, np.maximum(p[..., 1] - 1.05, .385 - p[..., 1])), np.maximum(shin(p) - .004, np.maximum(p[..., 1] - .43, .02 - p[..., 1])), wrist(p) - .003])
skin(inside); marks([2, 5])
save('night_tide')
