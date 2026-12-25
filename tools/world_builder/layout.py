"""Puts everything in its place: village, path, forest, arena. Writes out/layout.json, which build_map.gd turns into game/world/world.tscn.
Same seed, same map. Change a number here and run tools/build_world.py."""
import json
from rockwork import *
from land import *
from land import _climb, under
S = np.random.default_rng(2026)
FLATS = json.load(open(Path(__file__).parent / 'out/flat.json'))       # heights of the flat faces, measured on the stones (rocks.py)
ITEMS = []; ANIMALS = []; SMALL = {}          # ITEMS: single pieces. SMALL: plants by the hundred, drawn together
def ground(x, z): return float(height(np.array(float(x)), np.array(float(z))))
def put(piece, x, z, turn_=0., size=1., group='Village', solid=None, y=None, tilt=(0, 0), mirror=False, sink=0., stretch=1.):
    y = ground(x, z) - sink if y is None else y; M = turn('y', turn_) @ turn('x', tilt[0]) @ turn('z', tilt[1]) @ np.diag([size * (-1 if mirror else 1), size * stretch, size]); ITEMS.append(dict(piece=piece, at=[float(x), float(y), float(z)], basis=M.T.reshape(-1).round(5).tolist(), group=group, solid=solid)); return ITEMS[-1]
TRUNKS, STONES = [], []       # where trunks and rocks stand: nothing grows out of them
def small(piece, x, z, size=1., lay=.6, turn_=None, y=0.):
    """a plant, a leaf patch: leans with the ground by the share lay"""
    k = str(piece); m = .75 if k.startswith('bush') else .25 if k.startswith(('fern', 'pampas')) else 0. if k.startswith(('leaves', 'roots')) else .1
    if m and (any((x - a) ** 2 + (z - b) ** 2 < (r + m) ** 2 for a, b, r in TRUNKS) or any((x - a) ** 2 + (z - b) ** 2 < (r + m * .5) ** 2 for a, b, r in STONES)): return
    if k.startswith('leaves') and any((x - a) ** 2 + (z - b) ** 2 < r ** 2 for a, b, r in STONES): return
    if k.startswith('leaves'):       # a whole patch must lie on even ground, or its rim hangs in the air
        q = np.arange(0, 6.2, .8); R = 1.9 * size; g = height(x + R * np.cos(q), z + R * np.sin(q)); n0 = slope(np.array(float(x)), np.array(float(z))); flat = ground(x, z) - (n0[0] * R * np.cos(q) + n0[2] * R * np.sin(q)) / n0[1]
        if np.abs(g - flat).max() > .16: return
    if slope(np.array(float(x)), np.array(float(z)))[1] < (.90 if k.startswith('leaves') else .66) and not k.startswith('roots'): return
    n = slope(np.array(float(x)), np.array(float(z))); n = unit(n * lay + np.array([0, 1, 0]) * (1 - lay)); a = S.uniform(0, 360) if turn_ is None else turn_; e = unit(np.cross(n, [0, 0, 1.])); M = np.stack([e, n, np.cross(e, n)], 1) @ turn('y', a) * size; SMALL.setdefault(str(piece), []).append([round(float(q), 3) for q in (*M.T.reshape(-1), x, ground(x, z) + y, z)])
OPENED = [0, 0]
def rocks(work, group):
    for o in work.out:
        near_ = group == 'Rocks' and np.hypot(LINE[:, 0] - o['at'][0], LINE[:, 1] - o['at'][2]).min() < 7
        for t in range(9 if near_ else 0):       # the way must stay open: a rock that reaches into it moves back into the bank
            q = points(o)[::3]; g = q[:, 1] - height(q[:, 0], q[:, 2]); body = q[(g > .08) & (g < 2.1)]; d = path(body[:, 0], body[:, 2])[0] if len(body) else np.array([9.])
            if d.min() > 1.62 or o['at'][2] > 98: break
            j = np.hypot(LINE[:, 0] - o['at'][0], LINE[:, 1] - o['at'][2]).argmin(); away = unit(np.array([o['at'][0], o['at'][2]]) - LINE[j]); mv = min(1.72 - d.min(), .5); o['at'] = [o['at'][0] + away[0] * mv, o['at'][1], o['at'][2] + away[1] * mv]; OPENED[0] += 1
        else:
            if near_: OPENED[1] += 1; continue
        q = points(o); g = q[:, 1] - height(q[:, 0], q[:, 2]); low = q[(g > -.1) & (g < 1.4)]; solid = None
        if o['piece'] != 'cluster' and len(low) > 6: m = low[:, [0, 2]].mean(0); r = np.percentile(np.linalg.norm(low[:, [0, 2]] - m, axis=1), 60); (STONES.append((float(m[0]), float(m[1]), float(r * 1.1))) if o['piece'] != 'cluster' else 0); solid = ['at', float(m[0]), float(m[1]), float(max(r, .25))]
        ITEMS.append({**o, 'group': group, 'solid': solid})
# ---------- village ----------
HOUSE = dict(farm_a=(9.6, 7.2), farm_b=(7.6, 6.4), farm_c=(8.4, 7.4), town_a=(6., 4.8), town_b=(5.4, 5.), town_c=(7.2, 4.6)); PLAN = [('farm_b', -10.2, 125.0, 82), ('farm_a', -10.6, 112.8, 90), ('town_a', -8.6, 101.8, 94), ('town_c', 9.0, 123.2, -88), ('farm_c', 14.4, 111.6, -84), ('town_b', 8.8, 101.2, -96)]
BODY = dict(farm_a=((-.0, 0, 4.2, 2.8), (5.1, -.4, 1.1, 1.9)), farm_b=((0, 0, 3.4, 2.5), (-4.2, -.4, 1.1, 1.8)), farm_c=((0, 0, 3.8, 2.9),), town_a=((0, 0, 2.9, 2.3),), town_b=((0, 0, 2.6, 2.4), (-3.3, 0, .9, 1.8)), town_c=((0, 0, 3.5, 2.2),)); DECK = dict(farm_a=(-1.7, 3.1, 2.4, .5), farm_b=(-.4, 2.8, 2.2, .5), farm_c=(.1, 3.2, 2.0, .5))
def village():
    for n, x, z, a in PLAN: put(n, x, z, a, solid=['boxes', a, [list(b) for b in BODY[n]] + ([list(DECK[n])] if n in DECK else [])], y=1.0)
    def by(house, dx, dz, piece, a=0., solid=None, **k):     # beside a house, in the house's own directions
        n, x, z, t = [p for p in PLAN if p[0] == house][0]; v = turn('y', t) @ np.array([dx, 0, dz]); put(piece, x + v[0], z + v[2], t + a, solid=solid, **k)
    C = lambda r: ['c', r]
    put('well', 6.3, 112.6, 12, solid=C(1.0)); put('tub', 5.0, 110.9, 0, solid=C(.5)); put('lantern', 3.9, 97.2, 180, solid=C(.4)); put('lantern', -3.7, 97.0, 180, solid=C(.4)); put('signpost', 3.6, 100.0, 185, solid=C(.25))
    by('farm_a', 3.6, 3.4, 'jars', 200, C(.6)); by('farm_a', -4.2, 5.0, 'baskets', 20, C(.5)); by('farm_a', 2.5, 3.05, 'tools', 0); by('farm_a', -4.9, 2.2, 'bales', 80, C(.6)); by('farm_b', 3.9, 1.0, 'tub', 0, C(.5)); by('farm_b', 1.2, 3.3, 'baskets', 60, C(.4))
    by('town_a', 1.3, 2.75, 'bench', 0, ['box', .8, .25]); by('town_a', 2.6, 3.0, 'jars', 40, C(.6)); by('town_a', -3.8, 1.4, 'woodpile', 90, ['box', .45, 1.15]); by('town_c', 2.2, 3.0, 'bales', 70, C(.6)); by('town_c', -4.6, .6, 'woodpile', 0, ['box', .45, 1.15]); by('town_c', .4, 2.6, 'bench', 0, ['box', .8, .25]); by('town_b', 1.9, 3.2, 'tools', 0); by('farm_c', 5.2, 1.0, 'woodpile', 0, ['box', .45, 1.15])
    put('cart', -4.2, 106.9, 15, solid=C(.9)); put('washing', 14.8, 118.0, 8, solid=['box', 1.5, .2]); put('washing', -13.2, 118.9, -4, solid=['box', 1.5, .2]); put('rice_rack', -18.4, 119.0, 80, solid=['box', 1.8, .4]); put('rice_rack', -20.6, 113.5, 86, solid=['box', 1.8, .4]); put('rice_rack', -18.8, 107.0, 95, solid=['box', 1.8, .4]); put('bales', -16.6, 122.6, 30, solid=C(.6))
    for i in range(5):
        for j in range(4): put('radish', 18.6 + j * 1.15, 119.0 + i * 2.35, 90, group='Village')
    for i in range(4):
        for j in range(3): put('radish', -16.2 - j * 1.2, 100.5 + i * 2.35, 90)
    for i in range(3): put('radish', 7.0 + i * 1.25, 106.6, 90)
    n, x, z, t = [p for p in PLAN if p[0] == 'town_c'][0]; v = turn('y', t) @ np.array([.75, 0, 2.62]); put('old_man', x + v[0], z + v[2], t, group='People'); put('woman', -4.3, 109.4, 62, group='People'); put('farmer', 8.3, 108.55, 180, group='People', y=1.03); put('child', 5.4, 116.6, 215, group='People')
    v = turn('y', 215) @ np.array([-.13, 0, .385]); ANIMALS.append(dict(kind='shiba', at=[5.4 + v[0], ground(5.4 + v[0], 116.6 + v[2]), 116.6 + v[2]], yaw=215 + 90, stroked=True))
    def run(x0, z0, x1, z1, gap=()):        # a fence in 2 m lengths
        L = np.hypot(x1 - x0, z1 - z0); n = int(round(L / 2)); a = -np.degrees(np.arctan2(z1 - z0, x1 - x0))
        for i in range(n):
            if i in gap: continue
            t = i / n; x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t; put('fence_b' if S.uniform() < .16 else 'fence', x, z, a, solid=['fence', L / n])
    run(-5.6, 118.6, -13.6, 119.8); run(5.4, 117.6, 11.4, 117.2); run(17.4, 117.6, 23.4, 117.9); run(17.6, 117.8, 17.4, 129.8, (3,)); run(-5.2, 97.6, -13.2, 97.4); run(5.4, 96.8, 13.4, 97.0); run(-14.0, 98.0, -14.0, 108.0, (2,)); run(-14.6, 119.8, -22.6, 120.2); run(-4.6, 131.2, -16.6, 130.6); run(4.8, 131.0, 16.8, 130.4)
    put('pine_a', 12.8, 105.6, 40, 1.0, solid=C(.35)); put('maple_a', -5.0, 119.9, 10, .92, solid=C(.3)); put('pine_a', -14.8, 109.8, 200, 1.12, solid=C(.35), mirror=True); put('maple_a', 20.8, 104.8, 150, 1.0, solid=C(.3))
    w = Work(77)           # the rock pieces do quiet work here: edges, seats, corner stones
    for x, z, k, s in ((-4.6, 116.0, 'a', .72), (4.5, 129.6, 'c', 1.2), (-4.2, 129.4, 'a', 1.0), (12.2, 97.6, 'b', .95), (-13.4, 104.0, 'c', .8), (19.0, 113.8, 'a', 1.1)): w.place('block', (x, z), k, S.uniform(0, 360), s, .38, 20); w.foot(x, z, 1, .9, (.5, .9))
    rocks(w, 'Rocks')
def beside(m, side, off=2.35):
    """a spot on the level edge of the path, m metres along it"""
    k = np.abs(ALONG - m).argmin(); t = unit(LINE[min(k + 3, len(LINE) - 1)] - LINE[max(k - 3, 0)]); p = LINE[k] + np.array([-t[1], t[0]]) * side * off; return float(p[0]), float(p[1]), float(np.degrees(np.arctan2(t[0], t[1])))
# ---------- path: gate, steps, lanterns ----------
def way():
    put('gate', .0, 92.0, 0, group='Path', solid=['two', 2.35, .34]); put('great_cedar', -7.4, 82.0, 20, 1.0, group='Forest', solid=['c', 1.5], sink=.1)
    for x, z, a in ((-3.4, 93.4, 0), (3.4, 93.4, 0), *[beside(m, sd) for m, sd in ((52, 1), (72, -1), (92, 1), (111, 1), (131, -1), (148, 1), (140.5, 1), (158, -1))]): put('lantern', x, z, a, group='Path', solid=['c', .4])
    put('jizo', 29.0, 64.8, -118, group='Path', solid=['c', .7]); put('signpost', 21.7, 69.6, 40, group='Path', solid=['c', .25])
    w = Work(31)      # stairs: every tread as deep as a step and reaching under the next one, a kerb of rocks on both sides
    for foot, head, h0, h1, n in STAIRS:
        up = 1 if head > foot else -1; rise = (h1 - h0) / n
        for i in reversed(range(n)) if up < 0 else range(n):      # from the village on, so an extra step at the end moves nothing else
            if i == 0 and up < 0: kept = S.bit_generator.state
            s_ = foot + up * (i + .5) * TREAD; p, q = (np.array([np.interp(s_ + e, ALONG, LINE[:, 0]), np.interp(s_ + e, ALONG, LINE[:, 1])]) for e in (0, .1)); d = unit(q - p) * up; a = np.degrees(np.arctan2(-d[0], -d[1])); c = p + d * FLATS['stair_back']
            S.normal(); o = put('stair', c[0], c[1], a, 1., 'Path', y=h0 + rise * (i + 1) - FLATS['stair'], mirror=S.uniform() < .5); o['step'] = 1
            for sg in (-1, 1): e = p + np.array([-d[1], d[0]]) * sg * S.uniform(1.72, 1.95); w.place('block', e, S.choice(['a', 'b', 'c']), S.uniform(0, 360), S.uniform(.57, .74), .45, 20)
    S.bit_generator.state = kept; rocks(w, 'Path')
# ---------- arena ----------
FLAG = .008; TOP = FLATS['flagstone']
def arena():
    w = Work(5); w.cliff(24, 348); rocks(w, 'Arena rocks')
    P = lambda a, r: (r * np.sin(np.radians(a)), r * np.cos(np.radians(a)))
    for n, a, r, t, sol in (('fort_a', 206, 18.8, 26, ['box', 2.5, .4]), ('gate_wreck', 171, 19.4, -8, ['box', 2.1, .5]), ('fort_b', 153, 18.8, -26, ['box', 1.9, .4]), ('fort_b', 238, 18.8, 58, ['box', 1.9, .4]), ('banner_a', 196, 18.2, 14, ['c', .15]), ('banner_b', 162, 18.2, -10, ['c', .15]), ('banner_b', 292, 18.3, 100, ['c', .15]), ('banner_a', 60, 18.3, 250, ['c', .15]), ('clubs', 138, 18.2, -42, ['box', 1.2, .4]), ('campfire', 186, 18.1, 0, ['c', .7]), ('jars', 229, 18.5, 40, ['c', .6]), ('bales', 215, 18.8, 30, ['c', .6]), ('swords', 104, 18.1, 80, None), ('swords', 262, 18.2, 200, None), ('swords', 40, 18.2, 140, None)): x, z = P(a, r); put(n, x, z, t, group='Arena', solid=sol, y=0.)
    for a, r, z in ((20, 6, 1.), (95, 8.5, 1.2), (150, 5, .9), (200, 9.5, 1.1), (255, 7.0, 1.2), (310, 9, .95), (340, 3.0, .85), (60, 3.4, .9), (120, 10.2, 1.), (280, 3.6, .9), (175, 2.2, .85), (228, 5.6, .9), (5, 10.4, 1.1), (40, 12.5, 1.1), (130, 14, 1.), (215, 13.5, 1.2), (290, 13, 1.), (330, 14.5, 1.1)):
        x, z_ = P(a, r); put('flagstone', x, z_, S.uniform(0, 360), z, 'Arena', y=FLAG - TOP * z, mirror=S.uniform() < .5)['flat'] = 1      # paving: its face 8 mm above the earth, so no foot can sink into it
    for i in ITEMS:
        if i.get('flat'): i['solid'] = None
# ---------- forest ----------
def scatter(n, box, need, gap, keep):
    """points at least gap apart; need(x, z) says how welcome one is there, 0 to 1"""
    out = list(keep); new = []
    for _ in range(n):
        x, z = S.uniform(box[0], box[2]), S.uniform(box[1], box[3])
        if S.uniform() > need(x, z): continue
        g = gap(x, z) if callable(gap) else gap
        if all((x - a) ** 2 + (z - b) ** 2 > max(g, r) ** 2 for a, b, r in out): out.append((x, z, 0.)); new.append((x, z))
    return new
def forest():
    taken = [(i['at'][0], i['at'][2], 2.2) for i in ITEMS if i['group'] in ('Path', 'Rocks') and i['piece'] not in ('slab', 'cluster')] + [(-7.4, 82.0, 9.5), (-1.5, 78.0, 6.0), (-13.0, 88.5, 5.0)] + [(x, z, max(HOUSE[n]) * .5 + 3.6) for n, x, z, _ in PLAN]; grove = (32.5, 58.5)
    def welcome(x, z):
        d, s = path(np.array(x), np.array(z)); r = np.hypot(x, z); v = z > 95
        if d < 3.1 or r < 25.5: return 0
        if v: return .8 if abs(x) > 25 or z > 133.5 else 0
        return 1. if d < 14 or r < 34 else (.55 if d < 24 or r < 40 else .22)
    trees = scatter(5200, (-56, -46, 56, 146), welcome, lambda x, z: 3.0 if path(np.array(x), np.array(z))[0] < 12 else 4.1, taken); pt = []
    for x, z in trees:
        d = float(path(np.array(x), np.array(z))[0]); r = np.hypot(x, z); u = S.uniform(); size = S.uniform(.82, 1.22); st = S.uniform(.9, 1.14)
        if np.hypot(x - grove[0], z - grove[1]) < 9.5: k, size = 'bamboo_a', S.uniform(.85, 1.12)
        elif r < 33: k = 'dead_a' if u < .26 else 'dead_b' if u < .48 else 'maple_a' if u < .70 else 'cedar_c' if u < .82 else 'cedar_b'
        elif z > 95: k = 'pine_a' if u < .45 else 'maple_a' if u < .55 else 'cedar_a' if u < .8 else 'cedar_b'
        else: k = 'cedar_a' if u < .31 else 'cedar_b' if u < .55 else 'cedar_c' if u < .78 else 'cedar_d' if u < .90 else 'pine_a' if u < .93 else 'maple_a'
        if k[:4] in ('pine', 'mapl'):         # strong shapes: never two alike in one view, and no low boughs over the path
            alt = {'pine_a': 'pine_b', 'pine_b': 'pine_a', 'maple_a': 'maple_b', 'maple_b': 'maple_a'}; k = k if S.uniform() < .5 else alt[k]; close = lambda q: min([np.hypot(x - a, z - b) for a, b, c in pt if c == q] or [99])
            if close(k) < 17: k = alt[k]
            if close(k) < 17 or (k[:4] == 'pine' and d < 5.2): k = 'cedar_d'
        w = dict(cedar_a=.42, cedar_b=.36, cedar_c=.5, cedar_d=.45, pine_a=.36, pine_b=.4, maple_a=.28, maple_b=.3, dead_a=.36, dead_b=.36, bamboo_a=1.0)[k]; TRUNKS.append((x, z, w * size)); put(k, x, z, S.uniform(0, 360), size, 'Forest', ['c', w * size], tilt=(S.normal(0, 2.2), S.normal(0, 2.2)), mirror=S.uniform() < .5, sink=.05, stretch=st); pt.append((x, z, k))
        if k[0] in 'cp' and k != 'x' and d < 11 and S.uniform() < .5: a = S.uniform(0, 6.28); small(S.choice(['roots_a', 'roots_b']), x + .5 * np.cos(a), z + .5 * np.sin(a), S.uniform(.8, 1.2), 1.)
        if d < 13:
            for _ in range(int(S.integers(1, 4))): a = S.uniform(0, 6.28); q = S.uniform(.6, 1.5); small(S.choice(['fern_a', 'fern_b', 'grass_green'], p=[.42, .36, .22]), x + q * np.cos(a), z + q * np.sin(a), S.uniform(.7, 1.25))
        if k[:5] == 'maple': [small('leaves_red', x + S.normal(0, 1.3), z + S.normal(0, 1.3), S.uniform(.6, 1.1), 1., y=.01) for _ in range(3)]
    # rocks: banks at the bends, the doorway to the arena, boulders in the forest
    w = Work(52)
    def along(s0, s1, off, step, kinds, sink=(.28, .42), size=(.6, .95)):
        s = s0
        while s < s1: k = np.abs(ALONG - s).argmin(); p = LINE[k]; t = unit(LINE[min(k + 3, len(LINE) - 1)] - LINE[max(k - 3, 0)]); n = np.array([-t[1], t[0]]); q = p + n * (off + np.sign(off) * S.uniform(0, .8)); a = np.degrees(np.arctan2(-n[0] * np.sign(off), -n[1] * np.sign(off))) + 180; kd = kinds[S.integers(len(kinds))].split('.'); w.place(kd[0], q, kd[1], a, LIMIT[kd[0]][1] * S.uniform(*size), S.uniform(*sink), 10, lean=-6); (w.foot(*(p + n * (off - np.sign(off) * .7)), 1, .5, (.6, 1.1)) if S.uniform() < .6 else 0); s += step * S.uniform(.8, 1.3)
    wall = ['slab.edge', 'slab.edge', 'split.lie', 'split.up', 'block.a', 'slab.end']; along(s_of(5) - 4, s_of(6) + 4, 4.6, 2.7, wall); along(s_of(6) + 1, s_of(7) + 7, 4.4, 2.5, wall); along(s_of(8) + 1, s_of(9) + 3, -4.4, 2.4, wall)
    along(s_of(4), s_of(5), -4.6, 5.5, ['block.a', 'block.b', 'split.up'], (.3, .45), (.5, .9)); along(s_of(7), s_of(8) + 3, 4.6, 4.2, ['block.c', 'split.lie', 'block.a', 'slab.edge'], (.3, .45), (.5, .95))
    stack = ['slab.edge', 'split.lie', 'block.a', 'slab.edge', 'block.c', 'slab.flat']
    for off, step, size in ((3.6, 1.9, (.72, 1.)), (4.9, 2.1, (.62, .95)), (6.2, 2.6, (.5, .85))):
        for sg in (-1, 1): along(s_of(10) + 5, s_of(12) - (1 if sg > 0 else -1.5), sg * off, step, stack, (.10, .24), size)
    for off, step, size in ((3.25, 1.7, (.62, .86)), (4.6, 1.9, (.72, .98)), (6.0, 2.3, (.7, .95))):        # the doorway: solid rock from the ground up on both sides
        for sg in (-1, 1): along(s_of(12) - (1. if sg > 0 else -1.5), s_of(12) + 7.6, sg * off, step, stack, (.08, .20), size)
    for off, step in ((2.95, 1.35), (3.8, 1.5)): along(158.4, 165.6, off, step, ['block.b', 'block.a', 'slab.edge', 'block.c'], (.06, .16), (.62, .86))
    for m, off, k in ((161.6, 3.0, 'block.b'), (163.0, 2.9, 'slab.edge'), (164.4, 3.0, 'block.a')): along(m, m + .1, off, 1., [k], (.06, .10), (.74, .8))
    for m, off, k in ((143.6, 5.4, 'slab.edge'), (145.4, 5.1, 'block.a'), (146.6, 5.9, 'slab.edge'), (148.2, 5.2, 'split.lie'), (144.6, 6.6, 'block.c')): along(m, m + .1, off, 1., [k], (.05, .10), (.95, 1.))
    for off, step in ((4.55, 1.6), (5.6, 1.9)): along(s_of(10) + 3, s_of(12) - 2, off, step, ['slab.edge', 'block.a', 'split.lie', 'block.c', 'slab.edge'], (.16, .32), (.7, 1.))        # the steep dark side, broken up
    for m, off, k, sz in ((145.0, -3.15, 'a', 1.15), (146.3, -3.35, 'c', .95), (143.4, -3.2, 'b', .8)): k_ = np.abs(ALONG - m).argmin(); t = unit(LINE[min(k_ + 3, len(LINE) - 1)] - LINE[k_ - 3]); w.place('block', LINE[k_] + np.array([-t[1], t[0]]) * off, k, S.uniform(0, 360), sz, .16, 12)
    for m in np.arange(137, 153, .55):         # ferns and roots hold on to the slope
        x, z, _ = beside(m, 1, S.uniform(2.7, 6.4)); small(S.choice(['fern_a', 'fern_b', 'grass_green', 'roots_a'], p=[.4, .3, .15, .15]), x, z, S.uniform(.8, 1.3))
    for x, z in scatter(700, (-45, -40, 45, 94), lambda x, z: (4 < path(np.array(x), np.array(z))[0] < 18 and np.hypot(x, z) > 27) * .5, 6.5, [(a, b, 1.7) for a, b, _ in pt]):
        u = S.uniform(); w.place('split' if u < .25 else 'block' if u < .8 else 'slab', (x, z), {'split': 'up', 'block': 'b', 'slab': 'edge'}['split' if u < .25 else 'block' if u < .8 else 'slab'], S.uniform(0, 360), S.uniform(.7, 1.3), S.uniform(.32, .46), 16); w.foot(x, z, 1, 1.1)
    w.tidy(); rocks(w, 'Rocks')
    # nothing grows through a rock: trees that ended up inside or against a big one are taken out
    drop = [i for i in ITEMS if i['group'] == 'Forest' and i['piece'] != 'great_cedar' and any(np.hypot(i['at'][0] - a, i['at'][2] - b) < r + (.9 if i['piece'].startswith('dead') else .35) for a, b, r in STONES)]
    for i in drop: ITEMS.remove(i)
    gone = {(i['at'][0], i['at'][2]) for i in drop}; TRUNKS[:] = [t for t in TRUNKS if (t[0], t[1]) not in gone]; print('trees taken out of rocks:', len(drop))
    for x, z, a in ((8.6, 76.4, 40), (28.6, 57.0, 80), (7.0, 41.6, 12), (-12.4, 48.4, 165), (-25.4, 34.0, 100)): put('log', x, z, a, S.uniform(.9, 1.15), 'Forest', ['long', 2.2, .3], tilt=(0, S.normal(0, 3)), sink=.05)
    for x, z in ((6.6, 87.2), (12.5, 72.4), (28.2, 67.8), (9.2, 52.0), (-9.6, 47.0), (-22.8, 40.6), (3.4, 32.6)): put('stump', x, z, S.uniform(0, 360), S.uniform(.8, 1.2), 'Forest', ['c', .45], sink=.03)
    # two deer: a clear spot beside the path that he can see, and a clear way to run
    clear = lambda x, z, m: all(np.hypot(x - a, z - b) > r + m for a, b, r in TRUNKS + STONES) and slope(np.array(x), np.array(z))[1] > .90
    def run_clear(a, b): return all(clear(*(np.array(a) + (np.array(b) - a) * t), .45) for t in np.linspace(0, 1, 24))
    found = []
    for m in np.arange(84, 126, 1.5):
        for sd in (-1, 1):
            for off in (5.0, 6.0, 7.0, 8.0):
                x, z, _ = beside(m, sd, off)
                if not clear(x, z, .9) or path(np.array(x), np.array(z))[0] < 4.6: continue
                e = beside(m - 9, sd, 1.4); view = sum(not run_clear(e[:2], (x, z)) for _ in (0,))
                for a_ in np.linspace(0, 6.28, 25):
                    for L in (9., 13.):
                        g = (x + L * np.cos(a_), z + L * np.sin(a_))
                        if path(np.array(g[0]), np.array(g[1]))[0] > off + 4 and np.hypot(*g) > 28 and run_clear((x, z), g): found.append((view * 10 - L - .3 * path(np.array(g[0]), np.array(g[1]))[0], x, z, g, m))
    found.sort(key=lambda q: q[0]); two = []
    for q in found:
        if all(1.6 < np.hypot(q[1] - o[1], q[2] - o[2]) < 14 for o in two): two.append(q)
        if len(two) == 2: break
    for i, q in enumerate(two): ANIMALS.append(dict(kind='deer', at=[float(q[1]), ground(q[1], q[2]), float(q[2])], yaw=float(S.uniform(0, 360)), to=[[float(q[3][0]), float(q[3][1])]])); TRUNKS.append((q[1], q[2], .5)); print('deer', i, 'near path metre', q[4], np.round(q[1:3], 1), '->', np.round(q[3], 1))
    # ---- low growth, by how far from the path
    def strew(piece, n, box, need, size, lay=.6, y=0.):
        for _ in range(n):
            x, z = S.uniform(box[0], box[2]), S.uniform(box[1], box[3])
            if S.uniform() < need(x, z): small(piece, x, z, S.uniform(*size), lay, y=y)
    dist = lambda x, z: float(path(np.array(x), np.array(z))[0]); free = lambda x, z, m=1.0: all(np.hypot(x - a, z - b) > max(HOUSE[n]) * .5 + m for n, a, b, _ in PLAN); F = (-40, 14, 48, 95); inwood = lambda x, z: np.hypot(x, z) > 24 and z < 95
    patch = lambda x, z, k: noise(np.array([x, 0., z]), .35, k) + .35 * noise(np.array([x, 0., z]), 1.1, k + 1)
    strew('fern_a', 3600, F, lambda x, z: inwood(x, z) * (1.9 < dist(x, z) < 10) * (patch(x, z, 1) > -.05) * .62, (.7, 1.3)); strew('fern_b', 2600, F, lambda x, z: inwood(x, z) * (1.7 < dist(x, z) < 9) * (patch(x, z, 2) > .05) * .6, (.6, 1.15)); strew('grass_green', 4200, F, lambda x, z: inwood(x, z) * (1.4 < dist(x, z) < 6) * (patch(x, z, 3) > -.1) * .8, (.7, 1.5))
    strew('leaves_brown', 2600, F, lambda x, z: inwood(x, z) * (dist(x, z) < 8) * np.clip(.25 + 1.3 * patch(x, z, 11), 0, .9), (.6, 1.15), 1., .012); strew('leaves_red', 1500, (-40, 14, 48, 60), lambda x, z: (np.hypot(x, z) > 20) * (dist(x, z) < 7) * (patch(x, z, 5) > .1) * np.interp(z, [20, 60], [.8, .1]), (.8, 1.5), 1., .015); strew('bush_a', 900, F, lambda x, z: inwood(x, z) * (3.4 < dist(x, z) < 13) * (patch(x, z, 6) > .1) * .35, (.7, 1.4)); strew('bush_b', 600, F, lambda x, z: inwood(x, z) * (3.2 < dist(x, z) < 11) * (patch(x, z, 7) > .2) * .35, (.7, 1.3))
    V = (-26, 95, 28, 134); road = lambda x, z: dist(x, z) > 3.6 and np.hypot(x - 2, (z - 111) * 1.05) > 9.6 and free(x, z)
    strew('grass_dry', 6500, V, lambda x, z: road(x, z) * (.25 + .7 * (patch(x, z, 8) > .0)), (.7, 1.5)); strew('grass_green', 1800, V, lambda x, z: road(x, z) * (patch(x, z, 9) > .1) * .6, (.7, 1.3)); strew('pampas', 700, V, lambda x, z: road(x, z) * (abs(x) > 12 or z > 130 or z < 99) * (patch(x, z, 10) > .15) * .55, (.75, 1.2)); strew('leaves_brown', 500, V, lambda x, z: free(x, z, .3) * .2, (.7, 1.2), 1., .012); strew('leaves_red', 260, (-10, 114, 0, 125), lambda x, z: free(x, z, -.4) * .22, (.7, 1.1), 1., .015)
    for a in np.arange(-10, 318, 4.2):        # dry growth on the rim of the arena
        for _ in range(3): r = S.uniform(25.2, 31); x, z = r * np.sin(np.radians(a)), r * np.cos(np.radians(a)); (small(S.choice(['grass_dry', 'pampas', 'bush_b', 'grass_dry']), x, z, S.uniform(.8, 1.3)) if dist(x, z) > 2 else 0)
    for _ in range(260): a, r = S.uniform(0, 6.28), S.uniform(11.5, 18.6); (small('grass_dry', r * np.cos(a), r * np.sin(a), S.uniform(.5, .95)) if S.uniform() < .5 else small(S.choice(['leaves_red', 'leaves_brown']), r * np.cos(a), r * np.sin(a), S.uniform(.7, 1.3), 1., y=.012))
if __name__ == '__main__':
    village(); way(); arena(); forest()
    flat = [i for i in ITEMS if i.get('flat')]; print('highest paving inside the duel circle: %.1f cm' % (100 * max(i['at'][1] + TOP * abs(np.linalg.norm(np.array(i['basis'])[3:6])) for i in flat))); rk = [i for i in ITEMS if i['piece'] in PTS and not i.get('step') and not i.get('flat')]; json.dump(dict(items=ITEMS, animals=ANIMALS, small=SMALL, path=LINE[::6].round(2).tolist(), stairs=[even_line(k) for k in range(len(STAIRS))]), open(Path(__file__).parent / 'out/layout.json', 'w'))
    from collections import Counter
    print(len(ITEMS), dict(Counter(i['piece'] for i in ITEMS))); print('small', {k: len(v) for k, v in SMALL.items()}); bad = floating(rk); print('moved off the way:', OPENED); print('floating stones:', len(bad), bad[:5]); print('rock copies from 4 masters:', len(rk) + sum(1 for i in ITEMS if i.get('step') or i.get('flat')))
