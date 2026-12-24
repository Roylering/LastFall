"""Two pictures of the whole map that every piece looks at: the ground's colour and height, and the colour and amount of moss or dust.
This is how the same rock is dusty in the village, green in the forest and grey with ash in the arena."""
import numpy as np, json
from land import *
from wkit import rgb, ss, noise
STEP = .5
def linear(c): return np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92)
def mix(a, b, t): return a + (b - a) * t[..., None]
def maps():
    x0, z0, x1, z1 = BOUNDS; xs = np.arange(x0, x1 + .01, STEP); zs = np.arange(z0, z1 + .01, STEP); X, Z = np.meshgrid(xs, zs); H = height(X, Z); d, s = path(X, Z); r = np.hypot(X, Z); P = np.stack([X, 0 * X, Z], -1)
    n = noise(P, .55, 3) * .6 + noise(P, 1.7, 5) * .4; vill = ss(82, 95, Z + 3 * noise(P, .2, 1)); aren = ss(30, 19, r + 2 * noise(P, .4, 2))
    g = mix(np.broadcast_to(rgb('5d5a48'), X.shape + (3,)), rgb('67594a'), ss(-.25, .35, n))                     # forest floor: moss and needles
    g = mix(g, rgb('4b523a'), ss(.2, .6, noise(P, .33, 9)) * .7)
    v = mix(np.broadcast_to(rgb('9a907a'), X.shape + (3,)), rgb('878262'), ss(-.2, .4, n)); g = mix(g, v, vill)       # village: dry grass
    ash = mix(np.broadcast_to(rgb('978f82'), X.shape + (3,)), rgb('7f766a'), ss(-.2, .4, n)); g = mix(g, ash, aren)      # arena: ash
    w = np.where(vill > .5, 3.2, 1.55) + .55 * noise(P, .8, 7) + .25 * noise(P, 2.3, 8); trod = ss(w + .45, w - .15, d); square = ss(9.5, 7.8, np.hypot(X - 2, (Z - 111) * 1.05) + 1.2 * noise(P, .5, 4)); trod = np.maximum(trod, square)
    way = mix(np.broadcast_to(rgb('9b8f7b'), X.shape + (3,)), rgb('a89c85'), vill); way = mix(way, rgb('9a907f'), aren); way = way * (1 + .06 * n)[..., None]; g = mix(g, way, trod * np.where(r < 16, .4, 1))
    m = mix(np.broadcast_to(rgb('67703f'), X.shape + (3,)), rgb('a3946a'), vill); m = mix(m, rgb('8d8473'), aren); amount = .74 * (1 - vill) * (1 - aren) + .34 * vill * (1 - aren) + .30 * aren; steep = slope(X, Z)[..., 1]; g = mix(g, rgb('665748'), ss(.86, .72, steep) * .8 * (1 - .3 * aren))
    return np.dstack([linear(g), H]).astype(np.float32), np.dstack([linear(m), amount]).astype(np.float32), trod
def write(folder):
    a, b, _ = maps(); a.tofile(f'{folder}/ground_map.bin'); b.tofile(f'{folder}/area_map.bin'); x0, z0, x1, z1 = BOUNDS; w, h = a.shape[1], a.shape[0]
    json.dump(dict(w=w, h=h, rect=[x0 - STEP / 2, z0 - STEP / 2, w * STEP, h * STEP]), open(f'{folder}/maps.json', 'w'))
def terrain(name='land', step=.5, area=None):
    """the ground itself as one mesh"""
    from wkit import Piece, normals
    x0, z0, x1, z1 = area or BOUNDS; X, Z = np.meshgrid(np.arange(x0, x1 + .01, step), np.arange(z0, z1 + .01, step), indexing='ij'); Y = height(X, Z); I = np.arange(X.size).reshape(X.shape); a, b, c, d = I[:-1, :-1].ravel(), I[1:, :-1].ravel(), I[1:, 1:].ravel(), I[:-1, 1:].ravel()
    F = np.r_[np.c_[a, c, b], np.c_[a, d, c]]; V = np.stack([X, Y, Z], -1).reshape(-1, 3); F = F if normals(V, F)[:, 1].mean() > 0 else F[:, ::-1]; p = Piece(name); p.solid(V, F, (1, 1, 1), kind='ground'); return p
def hills():
    """rows of far hills with a ragged line of cedars on top, like stacked washes of ink"""
    from wkit import Piece
    p = Piece('hills'); r = np.random.default_rng(6)
    for k, (R, h, col) in enumerate(((330, 78, 'd3d1c0'), (240, 50, 'c4c5b3'), (165, 30, 'b0b5a3'))):
        a = np.linspace(0, 2 * np.pi, 1400); q = np.stack([np.cos(a) * 3, np.sin(a) * 3, 0 * a + k], 1); top = h * (.55 + .30 * noise(q, 1.1, k) + .16 * noise(q, 2.9, k + 3)); saw = np.abs((a * R / 5.5 + 3 * noise(q, 40, 2)) % 1 - .5) * 2; top = top + (1 - saw) * (2.2 + 2.4 * r.uniform(0, 1, len(a))) * (k > 0); V = np.stack([np.cos(a) * R, top, np.sin(a) * R + 45], 1); W = V.copy(); W[:, 1] = -12; v = np.empty((2 * len(a), 3)); v[::2] = V; v[1::2] = W; i = np.arange(len(a) - 1) * 2; F = np.r_[np.c_[i, i + 1, i + 2], np.c_[i + 1, i + 3, i + 2]]; c = np.tile(rgb(col), (len(v), 1)); c[1::2] = rgb('d2cdb6'); p.solid(v, F, c, wet=0, kind='distant')
    return p
if __name__ == '__main__':
    from pathlib import Path
    from wkit import save
    o = Path(__file__).resolve().parent / 'out'; o.mkdir(exist_ok=True); write(o); save(o / 'land.glb', terrain()); save(o / 'hills.glb', hills()); print('maps and land written')
