"""What he wears on his feet. Every pair stands on the same ankle, sole and length, because his gait stands on them: sole at 0, toes to 17 cm before the ankle."""
from tailor import *
B0 = np.array([A[0], 0, A[2]]); ALONG = lambda m: (m - B0.astype(f32)) @ FF.astype(f32); ACROSS = lambda m: (m - B0.astype(f32)) @ FS.astype(f32)
q_ = lambda a, b, c: B0 + FF * a + np.array([0, b, 0]) + FS * c
SHINC = lambda m: np.arctan2(m[..., 0] - .150 - .05 * (.35 - m[..., 1]), m[..., 2] + .004)            # angle round the shin, 0 = front, positive = outer side

def last(m, split=True, full=0.):
    """A shod foot: heel, arch, and toes in one round or two. full = how much rounder than the bare foot."""
    d = smin(ell(m, q_(-.028, .036, 0), (.031, .034, .034)), cap(m, q_(-.01, .070, 0), q_(.085, .037, -.004), .034, .024), .03)
    d = smin(d, cap(m, A + np.array([0, .03, 0]), q_(-.012, .050, 0), .032, .032), .02); d = smin(d, ell(m, A + FS * .024 + np.array([0, -.006, 0]), (.012, .015, .014)), .012); d = smin(d, ell(m, A - FS * .025 + np.array([0, .004, 0]), (.012, .015, .014)), .012)
    if split:
        small = smin(cap(m, q_(.080, .030, .016), q_(.128, .024, .015), .0215, .0170), cap(m, q_(.085, .028, .026), q_(.112, .021, .029), .0170, .0140), .014); big = cap(m, q_(.080, .031, -.019), q_(.148, .0245, -.0255), .0190, .0142)
        d = smin(d, small, .014); d = smin(d, big, .012); d = smax(d, -cap(m, q_(.100, .054, -.0085), q_(.185, .020, -.0095), .0026, .0062), .003); d = smax(d, -cap(m, q_(.108, .020, -.0085), q_(.185, .010, -.0095), .0016, .0062), .003)
    else: d = smin(d, cap(m, q_(.080, .034, -.004), q_(.132, .028, -.005), .029, .0235), .02); d = smin(d, cap(m, q_(.085, .030, .012), q_(.118, .024, .016), .024, .018), .012)
    return d - full
def shod(p, split=True, full=.0045, up=.0115, grow=.010):
    """The leg and the foot in one skin, for boots."""
    m = mirror(p); y = p[..., 1]; return smin(leg(m) - up - grow * ss(.22, .40, y), np.maximum(last(m, split, full), y - .20), .022)
def sole(p, split=True, thick=.013, out=.0045, full=.0045):
    """What touches the ground: the outline of the foot, a little wider."""
    m = mirror(p); y = p[..., 1]; flat_ = m.copy(); flat_[..., 1] = np.clip(y, .026, .026); d = last(flat_, split, full) - out; return np.maximum(d, np.abs(y - .0010 - thick / 2) - thick / 2)
LOF, HIF = (-.30, 0., -.13), (.30, .50, .20)

def tabi(shell, solemat, cord, top=.365, seed=0., lacing='cross', tris=26000, collar=.010, fold=.0030, wound=.0060):
    """Split-toed boots, quiet and close. Returns the distance field of the shaft."""
    f = lambda p: shod(p) - fold * (np.sin(p[..., 1] * 150 + 2.2 * np.sin(SHINC(mirror(p)) * 1.5 + seed)) * ss(.055, .085, p[..., 1]) * ss(.13, .10, p[..., 1])) - wound * ((p[..., 1] / .036 - SHINC(mirror(p)) / (2 * np.pi) + .14 * np.sin(SHINC(mirror(p)) * 2 + seed)) % 1.) * ss(.105, .125, p[..., 1])
    edge = lambda p: top + .016 * np.cos(SHINC(mirror(p))) ; cloth('softtabi', f, lambda p: np.maximum(p[..., 1] - edge(p), .006 - p[..., 1]), .009, LOF, (.30, top + .03, .20), .0030, tris, shell)
    v, F = mc(lambda p: sole(p).astype(f32), LOF, (.30, .03, .20), .0026, 7000); add('sole', v, F, solemat, weights)
    if collar: v, F = mc(lambda p: np.maximum(np.abs(f(p) - .0015) - .0052, np.abs(p[..., 1] - edge(p) + collar / 2) - collar / 2).astype(f32), (-.28, top - .03, -.12), (.28, top + .03, .13), .0027, 4500); add('softcuff', v, F, cord, weights)
    return f

def bands(p, starts, lift, thick, step=.0, wide=.030, low=.017):
    """Plates that lie across the foot like the tail of a crayfish, each one over the next towards the toes."""
    m = mirror(p); t = ALONG(m); y = p[..., 1]; base = np.maximum(last(m, False, .0045), y - .145); res = np.full(y.shape, 9., f32)
    for i, t0 in enumerate(starts): d = base - lift - .0016 * (len(starts) - i) - .10 * np.clip(t - t0, 0, wide); res = np.minimum(res, np.maximum.reduce([np.abs(d) - thick, np.abs(t + .35 * (y - .03) - t0 - wide / 2) - wide / 2, low - y]))
    return res
def edges(p, starts, lift, wide=.030, low=.017, w=.0030):
    """The rolled front edge of every plate."""
    m = mirror(p); t = ALONG(m); y = p[..., 1]; base = np.maximum(last(m, False, .0045), y - .145); res = np.full(y.shape, 9., f32)
    for i, t0 in enumerate(starts): d = base - lift - .0016 * (len(starts) - i) - .10 * wide; res = np.minimum(res, np.maximum.reduce([np.abs(d) - .0052, np.abs(t + .35 * (y - .03) - t0 - wide) - w, low - y]))
    return res
LOW, HIW = (-.29, 0., -.12), (.29, .20, .19)

def bell_boots(plate, iron, stud, pad):
    """Temple Bell: what a bell would walk on. A round bronze hoof on an iron plate, held by four rows of studs."""
    f = lambda p: shod(p, False, .0040, .0130, .002); cloth('softboot', f, lambda p: np.maximum(p[..., 1] - .175, .008 - p[..., 1]), .008, LOW, HIW, .0034, 9000, pad)
    st = (.066, .038, .010, -.018); v, F = mc(lambda p: bands(p, st, .0060, .0032).astype(f32), LOW, HIW, .0028, 15000); add('bootplate', v, F, plate, weights)
    cap_ = lambda p: np.maximum.reduce([np.abs(last(mirror(p), False, .0045) - .0050) - .0036, .090 - ALONG(mirror(p)) - .35 * (p[..., 1] - .03), .012 - p[..., 1]]).astype(f32); v, F = mc(cap_, LOW, (.29, .09, .19), .0027, 7000); add('boottoe', v, F, plate, weights)
    heel = lambda p: np.maximum.reduce([np.abs(last(mirror(p), False, .0045) - .0050) - .0036, ALONG(mirror(p)) + .012, .012 - p[..., 1], p[..., 1] - .072]).astype(f32); v, F = mc(heel, LOW, (.29, .09, .03), .0029, 4000); add('bootheel', v, F, plate, weights)
    v, F = mc(lambda p: np.minimum(edges(p, st, .0060), np.maximum(np.abs(f(p) - .0040) - .0062, np.abs(p[..., 1] - .112) - .0075)).astype(f32), LOW, HIW, .0026, 14000); add('bootrim', v, F, iron, weights)
    v, F = mc(lambda p: np.minimum(sole(p, False, .015, .0060), np.maximum(sole(p, False, .006, .0080), 0 * p[..., 0] - 9)).astype(f32), LOW, (.29, .03, .19), .0026, 7000); add('sole', v, F, iron, weights)
    L = []
    for s in (1, -1):
        for t0 in (.108, .082, .054, .026):
            for c in (-.024, 0., .024):
                o = q_(t0 - .35 * .045, .0, c * (1. if t0 > .05 else .85)); r = march(lambda q: last(mirror(q), False, .0045) - .0110, o[None], np.array([[0, 1., 0]]), .12, 0., 90)[0]
                if r[1] > .02: L.append(lock([(r - [0, .004, 0]) * [s, 1, 1], (r + [0, .003, 0]) * [s, 1, 1], (r + [0, .0065, 0]) * [s, 1, 1]], .0074, 1., 6, 8))
    many('bootstud', L, stud, weights)

def maple_boots(lacq, laces, gold, fur, leather):
    """Red Maple: lacquered plates laced in the colours of the tree, split at the toe, and bear fur where they meet the shin guard."""
    f = lambda p: shod(p, True, .0032, .0100, .002); cloth('softboot', f, lambda p: np.maximum(p[..., 1] - .175, .008 - p[..., 1]), .007, LOW, HIW, .0032, 11000, leather)
    st = (.074, .050, .026, .002); wd = .026; v, F = mc(lambda p: bands(p, st, .0040, .0028, wide=wd).astype(f32), LOW, HIW, .0027, 14000); add('bootplate', v, F, lacq, weights)
    toe = lambda p: np.maximum.reduce([np.abs(last(mirror(p), True, .0032) - .0040) - .0030, .094 - ALONG(mirror(p)) - .35 * (p[..., 1] - .03), .014 - p[..., 1]]).astype(f32); v, F = mc(toe, LOW, (.29, .08, .19), .0025, 8000); add('boottoe', v, F, lacq, weights)
    rm = lambda p: np.minimum(np.maximum(np.abs(last(mirror(p), True, .0032) - .0045) - .0044, np.abs(ALONG(mirror(p)) + .35 * (p[..., 1] - .03) - .097) - .0032), np.maximum(np.abs(last(mirror(p), True, .0032) - .0030) - .0052, np.abs(p[..., 1] - .017) - .0032)).astype(f32); v, F = mc(lambda p: np.maximum(rm(p), p[..., 1] - .1), LOW, (.29, .10, .19), .0024, 12000); add('bootrim', v, F, gold, weights)
    for i, t0 in enumerate(st):
        def lace(p, t0=t0, i=i): m = mirror(p); y = p[..., 1]; c = ACROSS(m); g = (c + 10.) % .0125 - .00625; d = np.maximum(last(m, False, .0045), y - .145) - .0040 - .0016 * (len(st) - i) - .10 * np.clip(ALONG(m) - t0, 0, wd); return np.maximum.reduce([np.abs(d - .0036) - .0026, np.abs(g) - .0044, np.abs(c) - .0385, np.abs(ALONG(m) + .35 * (y - .03) - t0 - wd * .52) - wd * .36, .024 - y]).astype(f32)
        v, F = mc(lace, LOW, HIW, .0025, 5000); add('bootlace', v, F, laces[i], weights)
    v, F = mc(lambda p: sole(p, True, .013, .0040, .0032).astype(f32), LOW, (.29, .03, .19), .0026, 6000); add('sole', v, F, leather, weights)
    r = np.random.default_rng(31); cu = lambda p: leg(mirror(p)) - .0200 - .0040 * np.sin(SHINC(mirror(p)) * 9 + 60 * p[..., 1]); cloth('softfurcuff', cu, lambda p: np.abs(p[..., 1] - .122) - .022, .012, (-.26, .08, -.12), (.26, .16, .11), .0032, 6000, fur); L = []
    for s in (1, -1):
        for y0, ln, n in ((.140, .030, 26), (.122, .034, 28), (.106, .030, 28)):
            for a0 in np.linspace(0, 2 * np.pi, n, endpoint=False) + r.uniform(0, 1): o = np.array([np.sin(a0), 0, np.cos(a0)]); k = march(cu, np.array([[.166, y0, -.008]]), o[None], .12, -.002)[0]; l = ln * r.uniform(.8, 1.2); L.append(lock([k * [s, 1, 1], (k + o * .010 - [0, l * .5, 0]) * [s, 1, 1], (k + o * .009 - [0, l, 0]) * [s, 1, 1]], .0070, .6, 5, 5))
    many('softfur4', L, fur, weights)

def paper_sandals(cordmat, strip, slip, wrap_top):
    """Paper Names: his own bare toes, strips of letters round foot and ankle, soles and laces twisted out of paper."""
    ft = lambda p: smin(leg(mirror(p)), foot(mirror(p), .0), .016)          # the foot he has on the road
    def wound(p): m = mirror(p); y = p[..., 1]; t = ALONG(m); u = np.where(y > .075, y + .02, .175 - t - .75 * np.maximum(y - .045, 0)); return ft(p) - .0040 - .0042 * ((u / .021 + .10 * np.sin(ACROSS(m) * 90)) % 1.)
    cloth('softfootwrap', wound, lambda p: np.maximum.reduce([ALONG(mirror(p)) - .082 - .10 * ACROSS(mirror(p)), p[..., 1] - wrap_top, .022 - p[..., 1]]), .006, LOW, HIW, .0028, 15000, strip)
    def so(p): m = mirror(p); fl = m.copy(); fl[..., 1] = .030; d = last(fl, False, .001) - .0055; c = ACROSS(m); w = .0022 * np.abs(np.sin(ALONG(m) * np.pi / .012 + np.pi * np.floor((c + .1) / .012) * .5)); return np.maximum(d - w * .6, np.abs(p[..., 1] - .0125) - .0112 + .0022 - w).astype(f32)
    v, F = mc(so, LOW, (.29, .035, .19), .0024, 15000); add('papersole', v, F, cordmat, weights); L = []
    onf = lambda a, b, c: march(ft, q_(a, .02, c)[None], np.array([[0, 1., 0]]), .13, 0., 90)[0] + [0, .0085, 0]
    for s in (1, -1):
        k = lambda P: [np.array(o) * [s, 1, 1] for o in P]; front = q_(.122, .026, -.0125); top_ = onf(.072, .13, -.004) + [0, .003, 0]
        for c, a in ((.046, .030), (-.044, .034)): L.append(lock(k([front, onf(.100, .12, -.008 + c * .12), onf(.070, .13, c * .52), q_(a + .010, .048, c * 1.02), q_(a, .018, c * 1.06)]), .0056, .95, 18, 7))
        for c in (.046, -.044): L.append(lock(k([q_(-.030, .018, c * .86), q_(-.024, .055, c * .98), A + FS * c * .92 + np.array([0, .018, 0]) + FF * .010, onf(.052, .16, c * .30) + [0, .002, 0]]), .0052, .95, 16, 7))
        ring = [A + np.array([0, .034, -.004]) + FF * np.cos(a) * .047 + FS * np.sin(a) * .044 + np.array([0, .012 * np.cos(a) * -1, 0]) for a in np.linspace(0, 2 * np.pi, 15)]; L.append(lock(k(ring), .0054, .95, 30, 7)); L.append(lock(k([o + np.array([0, .011, 0]) for o in ring]), .0050, .95, 30, 7))
        kn = A + FS * .046 + FF * .012 + np.array([0, .036, 0])
        for d1, ln in ((.016, .050), (-.012, .066)): L.append(lock(k([kn, kn + FS * .010 + FF * d1 + np.array([0, -.014, 0]), kn + FS * .012 + FF * d1 * 1.5 + np.array([0, -ln, 0])]), .0044, .9, 9, 6))
        strap('slip', [np.array(o) for o in k([kn + FS * .006, kn + FS * .016 + np.array([0, -.022, 0]), kn + FS * .014 + np.array([0, -.052, 0])])], sbox(-.009, 0, .009, .046), .0026, slip, weights, lambda q, s=s: FS * [s, 1, 1])
    many('papercord', L, cordmat, weights)
