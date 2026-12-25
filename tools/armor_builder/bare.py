"""His bare body: loincloth, war marks, and the drawing on his muscles. Also used by armor that leaves skin visible."""
from tailor import *

def muscles(cover=None):
    """Ink along the muscles, as the folds of his clothes are drawn."""
    show = lambda q: q
    def body_pen(name, L, w): pen(name, [(pts, w * k * 1.35) for pts, k in L], 'muscle', front_back, weights, .0016)
    body_pen('fold', [FRONT[0]] + mirror2([FRONT[0]]), .0046)
    body_pen('fold', FRONT[1:2], .0034); q = FRONT[2:8] + FRONT[8:]; body_pen('fold', q + mirror2(q), .0040)
    body_pen('fold', BACK[:1], .0062); body_pen('fold', BACK[1:] + mirror2(BACK[1:]), .0050)
    body_pen('fold', [([(.0, 1.425), (.001, 1.37), (0, 1.318)], .8), ([(.012, 1.452), (.034, 1.459), (.075, 1.464)], .8), ([(-.012, 1.452), (-.034, 1.459), (-.075, 1.464)], .8)], .0034)
    for s in (1, -1):
        k = lambda L, a, b, w=.0030: pen('fold', [(pts, w * z * 1.35) for pts, z in L], 'muscle', limb(s, a, b), weights, .0016, limb_axis(s, a, b))
        T = .05
        k([([(.020, .55 * T), (.070, .75 * T), (.112, 1.25 * T)], 1.2), ([(.030, 2.75 * T), (.075, 2.35 * T), (.118, 1.75 * T)], 1.1),       # shoulder cap
           ([(.125, 1.05 * T), (.170, 1.20 * T), (.225, 1.0 * T)], 1.1), ([(.150, -.9 * T), (.195, -.75 * T), (.235, -.35 * T)], .9), ([(.150, 2.6 * T), (.195, 2.3 * T), (.225, 2.35 * T)], 1.)], S, E)
        k([([(.010, .25 * T), (.055, .45 * T), (.120, .35 * T)], 1.), ([(.030, 2.2 * T), (.085, 1.95 * T), (.150, 1.7 * T)], .9)], E, H)
        k([([(.115, .95 * T), (.215, .80 * T), (.325, .55 * T)], 1.2), ([(.300, -.55 * T), (.352, -.75 * T), (.395, -.40 * T)], 1.15), ([(.315, .95 * T), (.360, .85 * T), (.392, .45 * T)], 1.),
           ([(.160, 1.75 * T), (.260, 1.65 * T), (.360, 1.70 * T)], 1.), ([(.230, 3.1 * T), (.300, 3.15 * T), (.380, 3.55 * T)], 1.1), ([(.230, 3.1 * T), (.300, 3.1 * T), (.380, 2.65 * T)], 1.)], HIP, K, .0040)
        k([([(-.026, .75 * T), (-.030, 0), (-.022, -.75 * T)], .8), ([(.032, .60 * T), (.040, 0), (.032, -.60 * T)], .9), ([(.075, .62 * T), (.150, .75 * T), (.225, .85 * T)], 1.),
           ([(.090, 3.15 * T), (.150, 3.1 * T), (.215, 3.2 * T)], 1.1), ([(.215, 2.45 * T), (.235, 2.9 * T), (.222, 3.15 * T)], .9), ([(.205, 3.85 * T), (.228, 3.5 * T), (.222, 3.15 * T)], .9), ([(.330, 2.4 * T), (.370, 2.3 * T), (.410, 2.2 * T)], .8)], K, A, .0036)

def scar(pts, w, pj, centre=spine_c, sewn=0.):
    """An old cut: a pale raised seam between two thin dark edges. sewn = distance between rough stitches."""
    w = w * 1.35; pts = np.array(pts, float); t = np.linspace(0, 1, len(pts)); c = CubicSpline(t, pts)(np.linspace(0, 1, 9)); d = np.gradient(c, axis=0); n = np.stack([-d[:, 1], d[:, 0]], 1) / np.linalg.norm(d, axis=1)[:, None]
    pen('scar', [(c, w)], 'scarskin', pj, weights, .0019, centre)
    env = np.sin(np.pi * np.linspace(.06, .97, 9))[:, None] ** .6
    pen('scar', [(c + n * w * .46 * env, w * .30), (c - n * w * .40 * env, w * .24)], 'scaredge', pj, weights, .0024, centre)
    if sewn:
        L = np.linalg.norm(np.diff(c, axis=0), axis=1).sum(); q = np.random.default_rng(int(L * 1e4))
        for u in np.arange(sewn, L - sewn * .6, sewn):
            i = u / L * 8; j = int(i); a = c[j] + (c[j + 1] - c[j]) * (i - j); m = n[j]; r = w * (.78 + .30 * q.uniform()); g = d[j] / np.linalg.norm(d[j]) * q.uniform(-.002, .002)
            pen('scar', [([a - m * r + g, a + m * r - g], w * .30)], 'scaredge', pj, weights, .0028, centre)

def pit(u, y, r, pj, centre=spine_c, seed=1):
    """Where an arrow came in: a small puckered star."""
    q = np.random.default_rng(seed); a = np.linspace(0, 2 * np.pi, 8, endpoint=False) + q.uniform(0, 1)
    patch('scar', blob(u, y, r, r * .9, seed), 'scarskin', pj, weights, .0018, .004, centre)
    pen('scar', [([(u + np.cos(b) * r * .45, y + np.sin(b) * r * .45), (u + np.cos(b) * r * q.uniform(1.25, 1.7), y + np.sin(b) * r * q.uniform(1.25, 1.7))], r * .22) for b in a], 'scaredge', pj, weights, .0024, centre)
    patch('scar', blob(u, y, r * .34, r * .30, seed + 5), 'scaredge', pj, weights, .0026, .004, centre)

def marks(only=None):
    """The eight war marks. Always the same place, in every armor."""
    T = .05; on = lambda i: only is None or i in only
    if on(1): scar([(C + .150, 1.330), (C + .062, 1.262), (C - .025, 1.205), (C - .128, 1.075)], .0160, front_back, sewn=.024)      # the cut through the crest
    if on(2): scar([(.088, 1.436), (.060, 1.380), (.012, 1.335), (-.052, 1.262)], .0088, front_back)
    if on(3): pit(-.112, 1.402, .0125, front_back, seed=4)
    if on(4): scar([(.150, 1.196), (.128, 1.176), (.100, 1.168)], .0088, front_back, sewn=.0105)
    if on(5):
        for a, b, w in ((.050, .30, .0062), (.082, .12, .0072), (.122, .28, .0058)): scar([(a, (b + .95) * T), (a + .010, (b + 1.5) * T), (a + .024, (b + 2.1) * T)], w, limb(1, E, H), limb_axis(1, E, H))
    if on(6): scar([(.165, 2.5 * T), (.200, 1.9 * T), (.225, 1.2 * T), (.262, .5 * T)], .0105, limb(-1, HIP, K), limb_axis(-1, HIP, K))
    if on(7): pit(C - .105, 1.392, .0105, front_back, seed=9); pit(C - .128, 1.345, .0095, front_back, seed=12)
    if on(8): scar([(.120, .15 * T), (.170, .35 * T), (.232, .10 * T)], .0095, limb(1, K, A), limb_axis(1, K, A)); scar([(.150, .55 * T), (.178, .15 * T)][:2] + [(.196, -.25 * T)], .0060, limb(1, K, A), limb_axis(1, K, A))

def flap(v):
    """The front flap hangs from the waist by the two front skirt bones, so it stays flat and the thighs lift it."""
    k = ss(1.010, .975, v[:, 1]); sd = ss(-.09, .09, v[:, 0]); return {'hips': 1 - k, 'skFL': k * sd, 'skFR': k * (1 - sd)}

SHIFT = np.array([.004, 0., -.016])            # his waist is slimmer without clothes: the same as fit.belt in armory.gd

def loincloth():
    under = lambda p: smin(bare(p, 0., False), ell(mirror(p), (0, .905, .070), (.034, .052, .034)), .030)
    tilt = lambda p: p[..., 1] - 1.012 + .020 * ss(.02, -.10, p[..., 2]) - .10 * np.maximum(np.abs(p[..., 0]) - .11, 0)
    def band(p):          # a long cloth twisted round the waist
        d = under(p); a = np.arctan2(p[..., 0], p[..., 2]); t = tilt(p); tw_ = .0035 * np.abs(np.sin((t * 70 + a * 5.5)))
        return smax(np.abs(d - .006) - .0085 - tw_, np.abs(t) - .0150, .008).astype(f32)
    v, F = mc(band, (-.19, .93, -.17), (.19, 1.08, .16), .0030, 9000); add('softband', v, F, 'cotton', weights)
    def pouch(p):         # passes between the legs and covers the seat
        d = under(p); x = np.abs(p[..., 0]); y = p[..., 1]; z = p[..., 2]
        w = np.where(z > .0, np.interp(y, [.84, .90, .96, 1.02], [.030, .050, .074, .098]), np.interp(y, [.84, .88, .93, .98, 1.02], [.030, .052, .088, .112, .124]))
        r = .0016 * np.abs(np.sin(x * 210 + y * 22))
        return np.maximum.reduce([np.abs(d - .0035) - .0042 - r, (x - w) * .8, tilt(p) - .004]).astype(f32)
    v, F = mc(pouch, (-.15, .80, -.17), (.15, 1.05, .16), .0032, 12000); add('softpouch', v, F, 'cotton', weights)
    edge = lambda y: .064 + .012 * (1.0 - y)
    def apron(p):         # the end of the cloth falls over the front
        x, y, z = p[..., 0], p[..., 1], p[..., 2]; yc = np.clip(y, .74, 1.03); f = .1235 + .010 * ss(1.02, .93, yc) - .012 * ss(.90, .76, yc) - 1.1 * x * x + .0045 * np.sin(x * 105 + 2.2 * np.sin(y * 9)) * ss(1.01, .90, yc)
        hem = .795 + .010 * np.sin(x * 40) - .06 * x
        return np.maximum.reduce([np.abs(z - f) - .0034, np.abs(x + .004 * np.sin(y * 30)) - edge(yc), hem - y, y - 1.022]).astype(f32)
    v, F = mc(apron, (-.10, .76, .06), (.10, 1.05, .17), .0030, 7000); add('softapron', v, F, 'cotton', flap)
    pen('cd_apron', [([(-.040, 1.000), (-.046, .92), (-.050, .835)], .0030), ([(.012, .996), (.008, .93), (.014, .85)], .0030), ([(.046, 1.000), (.050, .93), (.046, .87)], .0026)], 'inkline',
        lambda uv, off: np.stack([uv[:, 0], uv[:, 1], .1235 + .010 * ss(1.02, .93, uv[:, 1]) - .012 * ss(.90, .76, uv[:, 1]) - 1.1 * uv[:, 0] ** 2 + .0045 * np.sin(uv[:, 0] * 105 + 2.2 * np.sin(uv[:, 1] * 9)) * ss(1.01, .90, uv[:, 1]) + .0034 + off], 1), flap, .0016)
    m0 = np.array([.0914, 1.1205, .1678]) + SHIFT; t0 = np.array([.3242, -.7649, -.5567]); L = []          # a loop of the same cloth holds the scabbard
    for h, w in ((.176, .0068), (.194, .0064)):
        c = m0 + t0 * h; a = np.cross(t0, [0, 1, 0]); a /= np.linalg.norm(a); b = np.cross(t0, a); b /= np.linalg.norm(b); inward = np.array([-c[0], 0, -c[2]]); inward /= np.linalg.norm(inward)
        i = np.array([a @ inward, b @ inward]); i /= np.linalg.norm(i); q = lambda an, r: c + r * (np.cos(an) * (a * i[0] + b * i[1]) + np.sin(an) * (b * i[0] - a * i[1]))
        L.append(lock([q(.35, .062), q(.75, .030)] + [q(x, .0262) for x in (1.5, 2.4, 3.14, 3.9, 4.8)] + [q(5.53, .030), q(5.93, .062)], w, .9, 26, 7))
    many('softloop', L, 'cotton', one('hips'))
    dye('soft', .12, .25, .95)

BARE = dict(scarskin='d9a98a', scaredge='7a3f2e', muscle='73452c', cotton='d9cfb8')
if __name__ == '__main__':
    start(BARE, ['cotton'])
    skin(); muscles(); marks(); loincloth(); save('bare')
