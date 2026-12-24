"""The shape of the land: heights, the path, and where village, forest and arena are. Everything that is placed asks height() where the ground is.
Metres; x east, z south, y up; 0 = the arena floor. The plan is docs/World_plan.md."""
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial import cKDTree
from wkit import ss, noise

PATH = np.array([[0, 128], [1, 112], [0, 100], [0, 92], [4, 84], [17, 75], [25, 63], [17, 50], [-3, 45], [-16, 41.5], [-20, 35], [-11, 31], [-.5, 29.5], [3.4, 23.5], [0, 14]], float)
_t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(PATH, axis=0), axis=1))]
LINE = CubicSpline(_t, PATH)(np.linspace(0, _t[-1], 900)); ALONG = np.r_[0, np.cumsum(np.linalg.norm(np.diff(LINE, axis=0), axis=1))]
_tree = cKDTree(LINE)
def s_of(i): return ALONG[np.linalg.norm(LINE - PATH[i], axis=1).argmin()]
# height of the path itself, by metres walked
_S = [0, s_of(2) - 1, s_of(3) - 1, s_of(4), s_of(6), s_of(8), s_of(10), s_of(11), s_of(12), s_of(13) + 1, ALONG[-1] - 3, ALONG[-1]]
_H = [1.0, 1.0, 2.6, 2.8, 3.4, 2.9, 2.6, 2.6, 2.4, .75, .05, 0]
_climb = PchipInterpolator(_S, _H)
def path(x, z):
    """distance to the path, and metres walked at the nearest point"""
    d, i = _tree.query(np.stack([np.ravel(x), np.ravel(z)], 1)); return d.reshape(np.shape(x)), ALONG[i].reshape(np.shape(x))

def height(x, z):
    x = np.asarray(x, float); z = np.asarray(z, float); d, s = path(x, z); r = np.hypot(x, z); p3 = np.stack([x, 0 * x, z], -1)
    rough = .55 * noise(p3, .13, 2) + .22 * noise(p3, .37, 5)
    on = _climb(s)
    # the village: nearly flat
    vill = ss(86, 97, z) * ss(46, 30, np.abs(x)); wild = on + 1.1 + .9 * noise(p3, .06, 8) + rough
    side = ss(2.2, 7.5, d); h = on * (1 - side) + side * wild
    # banks that hide the arena, on its side of the path
    for (cx, cz), (ax, az), w, up in (((6, 57), (13, 3), 5.0, 3.2), ((-9, 33.5), (8.5, 5.0), 4.2, 3.4), ((9, 69), (8, 4), 4.5, 2.4), ((-8.0, 37.0), (7.5, 3.0), 3.0, 2.6), ((1.5, 36.8), (4.2, 3.4), 3.0, 3.0)):
        q = np.sqrt(((x - cx) / ax) ** 2 + ((z - cz) / az) ** 2); h = h + up * ss(1.5, .55, q) * ss(2.0, 4.0, d)
    h = h * (1 - vill) + vill * (1.0 + (.10 * noise(p3, .25, 3)) * ss(1.5, 5, d))
    # the arena: a hollow with one way in
    a = np.degrees(np.arctan2(x, z)); gap = ss(3.4, 1.6, d) * (z > 8)
    rim = 5.2 * ss(21.6, 24.0, r + .35 * noise(p3, .3, 4)) + 1.0 * ss(23, 29, r); bowl = np.where(r < 34, np.maximum(rim, 0), 0); keep = ss(36, 25, r)
    h = h * (1 - keep) + keep * bowl; inside = ss(19.5, 17.8, r); h = h * (1 - inside)
    way = np.where(s > s_of(12), ss(4.0, 2.2, d), ss(5.2, 2.6, d)); h = h * (1 - way) + way * on          # the path always wins
    h = np.where(r < 17.8, 0, h)
    # the world ends in rising ground
    edge = np.maximum.reduce([ss(40, 62, np.abs(x)), ss(-32, -52, z), ss(134, 152, z)]); return h + edge * 9
def slope(x, z, e=.4):
    gx = (height(x + e, z) - height(x - e, z)) / (2 * e); gz = (height(x, z + e) - height(x, z - e)) / (2 * e); n = np.stack([-gx, np.ones_like(gx), -gz], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True)
BOUNDS = (-66., -56., 66., 156.)         # x0, z0, x1, z1
