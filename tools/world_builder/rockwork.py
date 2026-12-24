"""Rock work: the Elden Ring way of building with four rocks. Turn, scale, mirror, sink, overlap.
Three rules are checked by measuring, not hoping: copies near each other show different faces, every stone touches the ground, and a wall has no holes."""
import numpy as np
from pathlib import Path
from scipy.spatial import ConvexHull, Delaunay
from wkit import turn, unit
from land import height, slope
_z = np.load(Path(__file__).parent / 'out/points.npz'); PTS = {k: _z[k] for k in ('slab', 'block', 'split', 'cluster')}; STONE = _z['cluster_id']
HULL = {k: ConvexHull(PTS[k][::9]).equations for k in ('slab', 'block', 'split')}
LIMIT = dict(slab=(.82, 2.3), block=(.57, 1.75), split=(.58, 1.75), cluster=(.45, 1.35))     # how far each may be scaled
POSE = dict(slab=dict(edge=turn('x', 90), end=turn('y', 90) @ turn('z', 90), flat=np.eye(3)), split=dict(up=np.eye(3), down=turn('z', 180), lie=turn('z', 90)),
            block=dict(a=np.eye(3), b=turn('x', 90), c=turn('z', 90)), cluster=dict(a=np.eye(3)))
def mat(o): return np.array(o['basis']).reshape(3, 3).T
def points(o): return PTS[o['piece']] @ mat(o).T + np.array(o['at'])
class Work:
    def __init__(self, seed): self.r = np.random.default_rng(seed); self.out = []; self.seen = {}
    def _like(self, piece, at, view, up):
        """how much this copy would look like the copies around it: 0 = twin next door, big = different or far away"""
        worst = 9.
        for a, v, u in self.seen.get(piece, []):
            d = np.hypot(at[0] - a[0], at[1] - a[1])
            if d < 26: worst = min(worst, np.arccos(np.clip(view @ v, -1, 1)) + .8 * np.arccos(np.clip(up @ u, -1, 1)) + d * .035)
        return worst
    def place(self, piece, at, pose, facing=0., size=1., sink=.33, tilt=12., stretch=.12, on=None, lean=0., view=None):
        """at = (x, z). facing = degrees round y, also the side it is looked at from. sink = share of its height under the ground. on = ground height, if not the land's."""
        r = self.r; lo, hi = LIMIT[piece]; size = float(np.clip(size, lo, hi)); best = None; f = np.radians(facing if view is None else view); look = -np.array([np.sin(f), 0, np.cos(f)])
        if piece == 'cluster':
            n = slope(np.array(at[0]), np.array(at[1])) if on is None else np.array([0, 1., 0]); x = unit(np.cross(n, [0, 0, 1.])); M = np.stack([x, n, np.cross(x, n)], 1) @ turn('y', r.uniform(0, 360)); S = np.diag([r.choice([-1., 1.]), 1, 1])
        else:
            for _ in range(40):
                flips = [np.eye(3), turn('x', 180), turn('y', 180), turn('z', 180)]; M = turn('y', facing + r.uniform(-20, 20)) @ turn('x', lean + r.normal(0, tilt * .5)) @ turn('z', r.normal(0, tilt)) @ POSE[piece][pose] @ flips[r.integers(4)]; S = np.diag([r.choice([-1., 1.]), 1, 1])
                L = M @ S; v, u = L.T @ look, L.T @ np.array([0, 1., 0]); far = self._like(piece, at, v, u) + r.uniform(0, .1)
                if best is None or far > best[0]: best = (far, M, S, v, u)
            _, M, S, v, u = best; self.seen.setdefault(piece, []).append((at, v, u))
        B = M @ S @ np.diag(size * (1 + r.uniform(-stretch, stretch, 3))); q = PTS[piece] @ B.T; x, z = at
        if piece == 'cluster':     # low enough that every one of its stones touches
            g = (height(q[:, 0] + x, q[:, 2] + z) if on is None else np.full(len(q), on)) - q[:, 1]; need = min(np.max(g[STONE == i]) - .35 * np.ptp(q[STONE == i][:, 1]) for i in np.unique(STONE)); y = need
        else:
            rim = q[q[:, 1] < np.percentile(q[:, 1], 45)]; g = np.percentile(height(rim[:, 0] + x, rim[:, 2] + z), 12) if on is None else on; y = g - q[:, 1].min() - sink * np.ptp(q[:, 1])
        self.out.append(dict(piece=piece, at=[float(x), float(y), float(z)], basis=B.T.reshape(-1).round(5).tolist())); return self.out[-1]
    def foot(self, x, z, n, around, rng=(.55, 1.2)):
        """debris where something big meets the ground"""
        for _ in range(n): a = self.r.uniform(0, 2 * np.pi); d = around * self.r.uniform(.75, 1.15); q = (x + d * np.cos(a), z + d * np.sin(a)); (self.place('cluster', q, 'a', 0, self.r.uniform(*rng)) if slope(np.array(q[0]), np.array(q[1]))[1] > .84 else 0)
    def across(self, o, facing):
        t = np.array([np.cos(np.radians(facing)), 0, -np.sin(np.radians(facing))]); return float(np.ptp(points(o) @ t)) / 2
    def tier(self, a0, a1, radius, on, size, mix, sink, lean, gaps=0., jut=.4, lap=.60):
        """a run of rocks shoulder to shoulder, each overlapping the last"""
        r = self.r; a = a0; before = None; kinds = list(mix); w = np.array([mix[k] for k in kinds], float); w /= w.sum()
        while a < a1:
            k = kinds[r.choice(len(kinds), p=w)]
            while k == before: k = kinds[r.choice(len(kinds), p=w)]
            before = k; piece, pose = k.split('.'); R = radius + r.uniform(-jut, jut); g = on(a) if callable(on) else on; x, z = R * np.sin(np.radians(a)), R * np.cos(np.radians(a))
            q = self.place(piece, (x, z), pose, a, LIMIT[piece][1] * r.uniform(*size), r.uniform(*sink), 9, on=g + r.uniform(-.2, .2), lean=lean); half = self.across(q, a)
            mid = a + np.degrees(half * lap / R); q['at'][0], q['at'][2] = float(R * np.sin(np.radians(mid))), float(R * np.cos(np.radians(mid))); a += np.degrees(2 * half * lap / R)
            if r.uniform() < gaps: a += np.degrees(r.uniform(1.0, 2.2) / R)
    def holes(self, a0, a1, top, radius):
        """looks at the wall from the middle of the arena and lists where bare earth shows: (angle, height)"""
        A, Y = np.meshgrid(np.arange(a0, a1, 1.5), np.arange(.35, 4.8, .45), indexing='ij'); bare = Y < np.vectorize(top)(A); d = np.linspace(radius - 3, radius + 4.5, 40); s, c = np.sin(np.radians(A)), np.cos(np.radians(A)); P = np.stack([s[..., None] * d, np.broadcast_to(Y[..., None], A.shape + (40,)), c[..., None] * d], -1)
        for o in self.out:
            if o['piece'] == 'cluster': continue
            q = (P - np.array(o['at'])) @ np.linalg.inv(mat(o)).T; e = HULL[o['piece']]; bare &= ~((q @ e[:, :3].T + e[:, 3]).max(-1) < 0).any(-1)
        return A[bare], Y[bare]
    def cliff(self, a0, a1, radius=20.6):
        """the wall round the arena, from angle a0 to a1 (0 = south, 90 = east): a foot, a face, a broken crest, then every hole is closed"""
        r = self.r; wave = lambda a, k=0: np.sin(np.radians(a * 3.1) + k) * .5 + np.sin(np.radians(a * 7.3) + 2 * k) * .35; crest = lambda a: 3.9 + .9 * wave(a, 1)
        self.tier(a0, a1, radius, 0., (.62, 1.0), {'slab.edge': 3, 'slab.end': 2, 'split.up': 2, 'split.down': 2, 'split.lie': 1.5, 'block.a': 1}, (.08, .18), -6)
        self.tier(a0 + 3, a1, radius + 1.7, lambda a: 2.0 + .6 * wave(a), (.62, 1.0), {'slab.edge': 3, 'slab.end': 1.5, 'split.lie': 2, 'split.down': 2, 'split.up': 1}, (.15, .28), -9)
        self.tier(a0 + 6, a1 - 4, radius + 3.4, lambda a: 4.0 + .9 * wave(a, 1), (.55, .9), {'split.up': 2, 'slab.flat': 2, 'slab.edge': 2, 'block.b': 2}, (.28, .42), -8, gaps=.4)
        for _ in range(90):
            A, Y = self.holes(a0 + 2, a1 - 2, lambda a: crest(a) - .3, radius)
            if len(A) == 0: break
            i = r.integers(len(A)); a, y = A[i], Y[i]; R = radius + .9 + .38 * y; p, pose = [('block', 'a'), ('block', 'b'), ('split', 'lie'), ('split', 'up'), ('block', 'c')][r.integers(5)]
            q = self.place(p, (R * np.sin(np.radians(a)), R * np.cos(np.radians(a))), pose, a, LIMIT[p][1] * r.uniform(.7, 1.), 0, 22, on=0., lean=-6); q['at'][1] = float(q['at'][1] + y - points(q)[:, 1].mean())
        a = a0
        while a < a1:              # fallen pieces at the foot
            R = radius - r.uniform(2.0, 2.6); x, z = R * np.sin(np.radians(a)), R * np.cos(np.radians(a))
            if r.uniform() < .40: self.place('block', (x, z), r.choice(['a', 'b', 'c']), a, r.uniform(.6, 1.1), .34, 25, on=0.)
            else: self.place('cluster', (x, z), 'a', 0, r.uniform(.7, 1.35), on=0.)
            a += np.degrees(r.uniform(2.0, 6.5) / R)
        self.tidy()
    def tidy(self):
        """takes out rocks that show only a thin tip, or nothing"""
        keep = []
        for o in self.out:
            q = points(o); up = q[:, 1] - height(q[:, 0], q[:, 2]) > .03; size = np.ptp(q, axis=0).max(); show = q[up]
            if len(show) and (o['piece'] == 'cluster' or np.sort(np.ptp(show, axis=0))[1] > .22 * size): keep.append(o)
        gone = len(self.out) - len(keep); self.out = keep; return gone
def floating(items, slack=.02):
    """every single stone must reach the ground, or rest on another rock"""
    bad = []
    for o in items:
        q = points(o); g = q[:, 1] - height(q[:, 0], q[:, 2]); ids = STONE if o['piece'] == 'cluster' else np.zeros(len(q), int)
        for i in np.unique(ids):
            if g[ids == i].min() > -slack:
                m = q[ids == i]; rest = any(((p['at'][0] - o['at'][0]) ** 2 + (p['at'][2] - o['at'][2]) ** 2 < 36) and p is not o and p['piece'] != 'cluster' and ((((m - np.array(p['at'])) @ np.linalg.inv(mat(p)).T) @ HULL[p['piece']][:, :3].T + HULL[p['piece']][:, 3]).max(1) < 0).any() for p in items)
                if not rest: bad.append((o['piece'], [round(v, 1) for v in o['at']], round(float(g[ids == i].min()), 2)))
    return bad
