"""His bare body: the same build that is under every outfit. Frame: x = his left, y = up, z = forward. Metres.

`bare(p)` is the body as a distance field. `skin(cover)` makes the mesh, without the parts an outfit covers.
The width of his chest, arms and shoulders comes from tools/ronin_builder, so he never changes size between outfits.
"""
import numpy as np, json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'ronin_builder'))
from sdf import *
from head import torso, onface, tw, td, tube
import kit
from kit import *
from scipy.interpolate import PchipInterpolator as PI

f32 = np.float32
META = json.loads((Path(__file__).resolve().parent / 'skeleton.json').read_text())      # joints, colours: written by the ronin's builder
J = META['joints']; P = {n: np.array(J[n][1], float) for n in J}; COL = dict(META['colors'])
S, E, H = P['upperarmL'], P['forearmL'], P['handL']
D = (E - S) / np.linalg.norm(E - S); OUT = np.array([abs(D[1]), abs(D[0]), 0.])          # down the upper arm, away from the body
U = (H - E) / np.linalg.norm(H - E); FO = np.array([abs(U[1]), abs(U[0]), 0.])           # down the forearm, outer side
HIP, K, A = P['thighL'], P['shinL'], P['footL']
T1 = (K - HIP) / np.linalg.norm(K - HIP); T2 = (A - K) / np.linalg.norm(A - K)
YAW = np.radians(13); FF = np.array([np.sin(YAW), 0, np.cos(YAW)]); FS = np.array([np.cos(YAW), 0, -np.sin(YAW)])   # along the foot, its outer side
Z = np.array([0, 0, 1.])

def oell(p, c, r, M):
    """An egg with its own axes (rows of M)."""
    return ell((p - np.array(c, f32)) @ np.array(M, f32).T, (0, 0, 0), r)

def groove(p, lines, R=.15, depth=.0060, wide=.0105):
    """A soft valley between two muscles, along lines given as (angle * R, height)."""
    u = np.arctan2(p[..., 0], p[..., 2]) * R; y = p[..., 1]; out = np.zeros(u.shape, f32)
    for pts, k in lines:
        c = CubicSpline(np.linspace(0, 1, len(pts)), np.array(pts, float))(np.linspace(0, 1, 9)); best = np.full(u.shape, 9., f32); al = np.zeros(u.shape, f32)
        for i in range(8):
            a, ab = c[i], c[i + 1] - c[i]; s_ = np.clip(((u - a[0]) * ab[0] + (y - a[1]) * ab[1]) / (ab @ ab), 0, 1); dd = np.hypot(u - a[0] - s_ * ab[0], y - a[1] - s_ * ab[1]); m_ = dd < best; best = np.where(m_, dd, best); al = np.where(m_, (i + s_) / 8, al)
        out = np.maximum(out, (depth * k * np.interp(al, [0, .15, .75, 1], [.3, 1, 1, .2]) * np.exp(-(best / wide) ** 2)).astype(f32))
    return out

ARM = np.array([OUT, D, Z]); FORE = np.array([FO, U, Z])
# Lines of the muscles as (angle * .15, height) seen from outside: a crisp side and a soft side. The ink follows the same lines.
FRONT = [([(.006, 1.315), (.045, 1.297), (.095, 1.308), (.128, 1.345)], 1.15),        # under the chest
         ([(.0, 1.296), (.0012, 1.215), (.0, 1.105)], .75),                             # middle of the belly
         ([(.006, 1.252), (.030, 1.248), (.050, 1.256)], .62), ([(.006, 1.205), (.030, 1.200), (.048, 1.207)], .62), ([(.007, 1.158), (.026, 1.153), (.043, 1.160)], .5),
         ([(.066, 1.280), (.060, 1.215), (.062, 1.140), (.050, 1.075)], .62),          # edge of the belly muscles
         ([(.142, 1.085), (.105, 1.045), (.062, .995)], .95),                           # hip line
         ([(.142, 1.290), (.118, 1.268), (.092, 1.272)], .6), ([(.152, 1.258), (.126, 1.236), (.098, 1.242)], .6), ([(.156, 1.224), (.132, 1.205), (.106, 1.212)], .5)]
C = np.pi * .15
BACK = [([(C, 1.455), (C, 1.33), (C, 1.19), (C, 1.045)], 1.45),                          # spine
        ([(C - .040, 1.402), (C - .052, 1.335), (C - .088, 1.285), (C - .150, 1.292)], 1.35),   # shoulder blade
        ([(C - .070, 1.075), (C - .078, 1.135), (C - .118, 1.215)], 1.05),
        ([(C - .058, 1.150), (C - .062, 1.095), (C - .046, 1.040)], .7),
        ([(C - .118, 1.418), (C - .078, 1.388), (C - .046, 1.378)], .8)]
FB = FRONT + BACK

def trunk(m):
    y = m[..., 1]; d = torso(m)
    d = smin(d, cap(m, (0, 1.60, .0), (0, 1.45, -.014), .052, .060), .03)
    d = smin(d, cap(m, (.055, 1.585, -.012), (.016, 1.462, .052), .0125, .011), .014)
    d = smin(d, cap(m, (.018, 1.458, .060), (.135, 1.452, .006), .009, .006), .016)
    d = smin(d, cap(m, (.036, 1.482, -.048), (.146, 1.452, -.024), .026, .027), .016)
    d = smin(d, cap(m, (.026, 1.455, -.060), (.022, 1.330, -.078), .026, .012), .014)            # the kite of muscle between the shoulder blades            # neck to shoulder
    d = smin(d, cap(m, (.147, 1.352, -.040), (.110, 1.165, -.050), .043, .021), .016)            # side of the back
    d = smin(d, oell(m, (.080, 1.362, -.072), (.044, .068, .031), np.array([[.96, .28, 0], [-.28, .96, 0], [0, 0, 1.]])), .010)                           # shoulder blades
    d = smin(d, cap(m, (.030, 1.27, -.076), (.027, 1.04, -.078), .020, .0255), .010)               # either side of the spine
    d = smax(d, -cap(m, (0, 1.40, .125), (0, 1.25, .112), .012, .010), .02)
    d = smin(d, ell(m, (.072, .955, -.052), (.076, .082, .070)), .035)                             # seat
    d = smin(d, ell(m, (0, .985, .018), (.128, .080, .088)), .03)
    return smax(d, .885 - y, .045)

def arm(m):
    d = cap(m, S + D * .02, E, .047, .040)
    d = smin(d, oell(m, S + D * .048 + OUT * .007, (.052, .080, .060), ARM), .013)                # shoulder cap
    d = smin(d, oell(m, S + D * .162 + Z * .017 - OUT * .004, (.034, .070, .038), ARM), .008)      # front of the arm
    d = smin(d, oell(m, S + D * .140 - Z * .020 + OUT * .004, (.038, .080, .037), ARM), .009)      # back of the arm
    d = smin(d, cap(m, E, E + U * .10, .0405, .039), .018)
    d = smin(d, oell(m, E + U * .068 + FO * .007 + Z * .010, (.035, .072, .035), FORE), .009)      # forearm, two muscles
    d = smin(d, oell(m, E + U * .078 - FO * .010 - Z * .006, (.031, .076, .033), FORE), .012)
    return smin(d, cap(m, E + U * .10, H + U * .006, .036, .0262), .022)

def leg(m):
    d = cap(m, (.088, .925, -.002), K, .083, .049)
    d = smin(d, ell(m, (.112, .755, .032), (.050, .150, .054)), .020)                              # front of the thigh
    d = smin(d, ell(m, (.152, .735, .010), (.040, .140, .052)), .016)
    d = smin(d, ell(m, (.103, .592, .038), (.026, .046, .027)), .012)                               # the drop above the knee
    d = smin(d, ell(m, (.156, .615, .030), (.020, .050, .024)), .012)
    d = smin(d, ell(m, (.102, .750, -.040), (.050, .140, .048)), .020)                              # back of the thigh
    d = smin(d, ell(m, (.068, .845, .004), (.040, .085, .055)), .025)
    d = smin(d, ell(m, K + np.array([-.001, .000, .024]), (.034, .040, .028)), .018)                 # kneecap
    d = smin(d, cap(m, K, A, .042, .0265), .02)
    d = smin(d, ell(m, K + T2 * .118 + np.array([.017, 0, -.020]), (.034, .084, .047)), .012)         # calf, two heads
    d = smin(d, ell(m, K + T2 * .132 + np.array([-.016, 0, -.017]), (.034, .088, .047)), .012)
    d = smin(d, cap(m, K + T2 * .05 + Z * .026, K + T2 * .33 + Z * .011, .017, .013), .014)           # shin
    d = smin(d, cap(m, A + np.array([0, .10, -.026]), A + np.array([0, -.045, -.036]), .010, .014), .012)
    return d

def foot(m, drop=.017):
    """Bare foot, flat on the ground. drop = how much lower it stands without a sandal under it."""
    B = np.array([A[0], 0, A[2]]); q = lambda a, b, c: B + FF * a + np.array([0, b, 0]) + FS * c
    d = smin(ell(m, q(-.028, .046 - drop, 0), (.031, .032, .034)), cap(m, q(-.01, .072, 0), q(.085, .044 - drop, -.004), .034, .024), .03)
    d = smin(d, cap(m, A + np.array([0, .03, 0]), q(-.012, .050, 0), .032, .032), .02)
    d = smin(d, ell(m, A + FS * .026 + np.array([0, -.006, 0]), (.012, .015, .014)), .010); d = smin(d, ell(m, A - FS * .027 + np.array([0, .004, 0]), (.012, .015, .014)), .010)
    d = smin(d, cap(m, q(.08, .040 - drop, .018), q(.118, .036 - drop, .014), .019, .017), .02); d = smin(d, cap(m, q(.08, .041 - drop, -.018), q(.125, .037 - drop, -.018), .021, .017), .02)
    for i, (c, l) in enumerate(((-.024, .158), (-.004, .150), (.010, .143), (.023, .133), (.035, .121))):
        d = smin(d, cap(m, q(.105, .036 - drop, c * .95), q(l, .031 - drop, c), .0115 - .0012 * (i > 0) - .0005 * i, .0105 - .0018 * (i > 0) - .0005 * i), .0035)
    return smax(d, .003 - m[..., 1], .004)

def bare(p, relief=1., feet=True):
    m = mirror(p); y = p[..., 1]
    d = trunk(m)
    if relief:
        mask = ss(1.50, 1.44, y) * ss(.93, .99, y) * relief
        d = d + groove(m, FB) * mask
    d = smin(d, arm(m), .020)
    l = leg(m)
    if feet: l = smin(l, foot(m), .016)
    return smin(d, l, .028).astype(f32)

def weights(v):
    v = np.asarray(v, float); m = v.copy(); m[:, 0] = np.abs(m[:, 0]); y = v[:, 1]; mf = m.astype(f32)
    dt, da = trunk(mf), arm(mf); left = v[:, 0] > 0; o = {}
    def put(n, w): o[n] = o.get(n, 0) + w
    a = ss(-.028, .034, dt - da) * (y > .80); t = (m - S) @ D
    up = a * ss(-.055, .035, t); sh = np.maximum(.55 * ss(.085, .175, m[:, 0]) * ss(1.31, 1.43, y) * (1 - a), a - up)
    fo = ss(-.040, .036, (m - E) @ U) * up; ha = ss(-.014, .012, (m - H) @ U) * fo
    for k, s in (('L', left), ('R', ~left)):
        put('shoulder' + k, sh * s); put('upperarm' + k, (up - fo) * s); put('forearm' + k, (fo - ha) * s); put('hand' + k, ha * s)
    r = 1 - up - sh
    n = ss(1.44, 1.50, y); c = ss(1.13, 1.28, y) * (1 - n); s_ = ss(1.03, 1.12, y)
    lg = ss(.985, .845, y - .055 * ss(.0, -.08, v[:, 2])); h = r * (1 - n - c)
    put('neck', r * n); put('chest', r * c); put('spine', h * s_); low = h * (1 - s_)
    put('hips', low * (1 - lg)); side = ss(-.028, .028, v[:, 0]); kn = ss(.055, -.055, y - K[1]); ft = ss(.112, .072, y) * ((m[:, 2] < 9) * 1.)
    ft = np.maximum(ft, ss(.10, .08, y))
    for k, w in (('L', side), ('R', 1 - side)):
        put('thigh' + k, low * lg * w * (1 - kn)); put('shin' + k, low * lg * w * kn * (1 - ft)); put('foot' + k, low * lg * w * kn * ft)
    return o

def skinmesh(h=.0032, tris=None):
    """Half of him is sculpted, the other half is its mirror image."""
    hi = (.40, 1.535, .185); lo = (0., 0., -.165)
    ax = [np.arange(lo[i], hi[i] + h, h, dtype=f32) for i in range(3)]; vol = np.empty([len(a) for a in ax], f32); Y, Zz = np.meshgrid(ax[1], ax[2], indexing='ij')
    for i in range(0, len(ax[0]), 12):
        x = ax[0][i:i + 12]; q = np.empty((len(x),) + Y.shape + (3,), f32); q[..., 0] = x[:, None, None]; q[..., 1] = Y; q[..., 2] = Zz; vol[i:i + 12] = bare(q)
    vol = np.concatenate([vol[:0:-1], vol], 0)
    v, F, _, _ = measure.marching_cubes(vol, 0, spacing=(h,) * 3, gradient_direction='ascent'); v = v + np.array([-ax[0][-1], lo[1], lo[2]])
    a, b, c = v[F[:, 0]], v[F[:, 1]], v[F[:, 2]]
    if np.einsum('ij,ij->i', a, np.cross(b, c)).sum() < 0: F = F[:, ::-1]
    v, F = fs.simplify(v.astype(f32), F.astype(np.int32), target_reduction=1 - (tris or 34000) / len(F), agg=4)
    return v, F.astype(np.int64)

def cached():
    f = Path(__import__('tempfile').gettempdir()) / 'bare_skin.npz'
    if f.exists() and f.stat().st_mtime > Path(__file__).stat().st_mtime: q = np.load(f); return q['v'], q['F']
    v, F = skinmesh(); np.savez(f, v=v, F=F); return v, F

def keep_faces(v, F, ok, n=None):
    F = F[ok]; u, i = np.unique(F, return_inverse=True); return v[u], i.reshape(-1, 3), (None if n is None else n[u])

def skin(cover=None, top=1.505, where=None):
    """The bare skin an outfit leaves visible. cover(p) < 0 = inside the clothes; top = where the neck of the head model begins."""
    v, F = cached(); n = normals(v, F); c = v[F].mean(1); ok = c[:, 1] < top; mc_ = c.copy(); mc_[:, 0] = np.abs(mc_[:, 0])
    ok &= ~(((mc_ - H) @ U > .010) & (mc_[:, 0] > .28))                       # his hands are a model of their own
    if where is not None: ok &= where(c)
    if cover is not None: ok &= (np.max([cover(v[F[:, i]].astype(f32)) for i in range(3)], 0) > -.003)
    v, F, n = keep_faces(v, F, ok, n); add('bareskin', v, F, 'skin', weights, n)

# ---- drawing on the body ----
def onto(start, way, off, f=None):
    """From points outside, along `way`, to the skin."""
    f = f or bare; way = np.asarray(way, float); way = way / np.linalg.norm(way, axis=-1, keepdims=True); p = np.array(start, float); p, way = np.broadcast_arrays(p, way); p = p.copy()
    for _ in range(90): p += way * np.clip(f(p.astype(f32)), -.02, .02)[:, None] * .75
    return p - way * off
front_back = lambda uy, off: around(lambda p: np.minimum(trunk(mirror(p)) + groove(mirror(p), FB) * ss(1.50, 1.44, p[..., 1]) * ss(.93, .99, p[..., 1]), leg(mirror(p))), R=.15, z0=0., r0=.34)(uy, off)
def limb(side, a, b, start=.13, zero=None):
    """(metres down the limb, angle * .05) -> skin. Angle 0 = front, positive = outer side."""
    a, b = np.array(a, float), np.array(b, float); x = (b - a) / np.linalg.norm(b - a); o = np.array([1., 0, 0]); o -= x * (o @ x); o /= np.linalg.norm(o); z = np.cross(x, o); z *= np.sign(z[2])
    def g(uv, off):
        an = uv[:, 1] / .05; w = np.outer(np.cos(an), z) + np.outer(np.sin(an), o); q = onto(a + np.outer(uv[:, 0], x) + w * start, -w, off); return q * [side, 1, 1]
    return g
def limb_axis(side, a, b):
    a, b = np.array(a, float) * [side, 1, 1], np.array(b, float) * [side, 1, 1]; x = (b - a) / np.linalg.norm(b - a); return lambda q: a + np.outer((q - a) @ x, x)
